#!/usr/bin/env python3
"""Archive one complete successful run per packaging workflow in a prerelease."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import zipfile

SPECS = {
    '.github/workflows/release.yml': ('release', {
        'Marker-android-universal', 'Marker-macos-universal',
        'Marker-windows-x64', 'Marker-linux-x64', 'Marker-linux-arm64'}),
    '.github/workflows/ubuntu-store.yml': ('snap', {
        'marker-document-snap-x64', 'marker-document-snap-arm64'}),
    '.github/workflows/self-hosted.yml': ('self-hosted', {
        'Marker-parallels-windows-x64', 'Marker-parallels-linux-arm64'}),
    '.github/workflows/windows-store.yml': ('windows-store', None),
}
MARKER = '<!-- marker-latest-build:'


class GitHub:
    def __init__(self, repo):
        self.repo = repo
        self.base = f'repos/{repo}'

    def command(self, *args, output=None):
        result = subprocess.run(['gh', *args], check=True, stdout=output or subprocess.PIPE)
        return result.stdout

    def api(self, endpoint, method='GET', fields=None):
        args = ['api', endpoint, '--method', method]
        for key, value in (fields or {}).items():
            args += ['-F' if isinstance(value, (bool, int)) else '-f',
                     f'{key}={json.dumps(value) if isinstance(value, bool) else value}']
        raw = self.command(*args)
        return json.loads(raw) if raw else None

    def pages(self, endpoint, key=None):
        raw = self.command('api', endpoint, '--paginate', '--slurp')
        return [item for page in json.loads(raw) for item in (page[key] if key else page)]

    def download(self, endpoint, destination):
        with destination.open('wb') as output:
            self.command('api', endpoint, '-H', 'Accept: application/octet-stream', output=output)


def metadata(release):
    match = re.search(re.escape(MARKER) + r'(.*?) -->', release.get('body') or '')
    if not match:
        return None
    try:
        data = json.loads(match[1])
        expected = f"build-{data['kind']}-{data['run_id']}-{data['attempt']}"
        if release['tag_name'] == expected:
            return data
    except (ValueError, KeyError, TypeError):
        pass
    return None


def order(data):
    return int(data['number']), int(data['attempt'])


def digest(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def archive_run(gh, run):
    if (run['status'] != 'completed' or run['conclusion'] != 'success'
            or run['event'] not in ('push', 'workflow_dispatch')
            or run['head_repository']['full_name'] != gh.repo):
        return None
    spec = SPECS.get(run['path'].split('@')[0])
    if spec is None:
        raise ValueError('Unsupported workflow')
    kind, expected = spec
    prefix = f'{gh.base}/actions/runs/{run["id"]}'
    data = dict(kind=kind, workflow_id=run['workflow_id'], run_id=run['id'],
                number=run['run_number'], attempt=run['run_attempt'])
    releases = gh.pages(f'{gh.base}/releases?per_page=100')
    owned = [(r, metadata(r)) for r in releases]
    owned = [(r, m) for r, m in owned if m and m.get('workflow_id') == run['workflow_id'] and m.get('kind') == kind]
    if any(not r['draft'] and order(m) > order(data) for r, m in owned):
        print('A newer successful build is already archived; skipping stale run.')
        return None
    tag = f'build-{kind}-{run["id"]}-{run["run_attempt"]}'
    current = next((r for r, m in owned if r['tag_name'] == tag), None)
    if current is not None and not current['draft']:
        verify_archived(gh, current, expected)
        clean_previous(gh, run, data, current, owned)
        print(f'Existing successful archive verified: {tag}')
        return tag
    artifacts = gh.pages(f'{prefix}/artifacts?per_page=100', 'artifacts')
    if kind == 'self-hosted' and not artifacts:
        return None  # Validation-only runs do not replace the latest packages.
    names = {item['name'] for item in artifacts}
    if expected is None:
        if len(names) != 1 or not re.fullmatch(r'Marker-Microsoft-Store-x64-\d+\.\d+\.\d+\.\d+', next(iter(names), '')):
            raise ValueError('Missing or unexpected MSIX artifact')
    elif names != expected:
        raise ValueError('Incomplete architecture set; keeping previous build')
    if len(names) != len(artifacts) or any(a['expired'] or a['size_in_bytes'] <= 0 for a in artifacts):
        raise ValueError('Expired, duplicate or empty artifacts')
    with tempfile.TemporaryDirectory(prefix='marker-latest-build-') as temp:
        files = []
        for artifact in artifacts:
            file = Path(temp, artifact['name'] + '.zip')
            gh.download(f'{gh.base}/actions/artifacts/{artifact["id"]}/zip', file)
            if not zipfile.is_zipfile(file):
                raise ValueError('Downloaded artifact is not a ZIP')
            with zipfile.ZipFile(file) as archive:
                if not archive.namelist() or archive.testzip() is not None:
                    raise ValueError('Artifact ZIP failed integrity validation')
            files.append(file)
        checksums = Path(temp, 'SHA256SUMS.txt')
        checksums.write_text(''.join(f'{digest(f)}  {f.name}\n' for f in files), encoding='utf-8')
        files.append(checksums)
        if current is None:
            body = (f'{MARKER}{json.dumps(data, sort_keys=True)} -->\n'
                    f'Latest successful {kind} build. Replaced only after a complete successful archive.\n\n'
                    f'Workflow: https://github.com/{gh.repo}/actions/runs/{run["id"]}\n'
                    f'Workflow commit: `{run["head_sha"]}`\n\n'
                    'The archive tag uses the default branch; consult the workflow for the built source.\n\n'
                    'Download and extract the ZIP for your platform. Not a stable app release.')
            current = gh.api(f'{gh.base}/releases', 'POST', dict(
                tag_name=tag, name=f'Latest successful build · {kind}',
                body=body, draft=True, prerelease=True, make_latest='false'))
        if current['draft']:
            gh.command('release', 'upload', tag, *map(str, files), '--clobber', '--repo', gh.repo)
        assets = gh.pages(f'{gh.base}/releases/{current["id"]}/assets?per_page=100')
        if {a['name'] for a in assets} != {f.name for f in files}:
            raise ValueError('Release asset set mismatch; previous build retained')
        for asset in assets:
            local = next(f for f in files if f.name == asset['name'])
            if asset['size'] != local.stat().st_size:
                raise ValueError('Release asset size mismatch')
            remote = Path(temp, 'verify-download')
            gh.download(f'{gh.base}/releases/assets/{asset["id"]}', remote)
            if digest(remote) != digest(local):
                raise ValueError('Release asset checksum mismatch')
        if current['draft']:
            gh.api(f'{gh.base}/releases/{current["id"]}', 'PATCH', dict(draft=False, prerelease=True, make_latest='false'))
    clean_previous(gh, run, data, current, owned)
    print(f'Archived and verified: https://github.com/{gh.repo}/releases/tag/{tag}')
    return tag


def verify_archived(gh, release, expected):
    """A retry after partial cleanup uses the verified durable copy."""
    assets = gh.pages(f'{gh.base}/releases/{release["id"]}/assets?per_page=100')
    names = {a['name'] for a in assets}
    packages = names - {'SHA256SUMS.txt'}
    if expected is None:
        valid = len(packages) == 1 and all(re.fullmatch(
            r'Marker-Microsoft-Store-x64-\d+\.\d+\.\d+\.\d+\.zip', name)
            for name in packages)
    else:
        valid = packages == {name + '.zip' for name in expected}
    if not valid or 'SHA256SUMS.txt' not in names or len(names) != len(assets):
        raise ValueError('Existing archive is incomplete')
    with tempfile.TemporaryDirectory() as temp:
        manifest = next(a for a in assets if a['name'] == 'SHA256SUMS.txt')
        local = Path(temp, 'manifest')
        gh.download(f'{gh.base}/releases/assets/{manifest["id"]}', local)
        entries = {}
        for line in local.read_text(encoding='utf-8').splitlines():
            match = re.fullmatch(r'([0-9a-f]{64})  (.+)', line)
            if not match or match[2] in entries:
                raise ValueError('Invalid archive checksums')
            entries[match[2]] = match[1]
        if set(entries) != packages:
            raise ValueError('Archive checksum inventory mismatch')
        for asset in assets:
            if asset['name'] == 'SHA256SUMS.txt':
                continue
            gh.download(f'{gh.base}/releases/assets/{asset["id"]}', local)
            if local.stat().st_size != asset['size'] or digest(local) != entries[asset['name']]:
                raise ValueError('Existing archive is corrupt')


def clean_previous(gh, run, data, current, owned):
    # The old release is never removed until ALL new assets are verified/published.
    for old, info in owned:
        if old['id'] != current['id'] and order(info) <= order(data):
            gh.command('release', 'delete', old['tag_name'], '--yes', '--cleanup-tag', '--repo', gh.repo)
    # Release assets now hold the durable copy. Remove only completed packaging
    # runs of this workflow; never delete an active run or another workflow's data.
    runs = gh.pages(f'{gh.base}/actions/workflows/{run["workflow_id"]}/runs?per_page=100', 'workflow_runs')
    for previous in runs:
        if previous['status'] != 'completed' or (previous['run_number'], previous['run_attempt']) > order(data):
            continue
        for artifact in gh.pages(f'{gh.base}/actions/runs/{previous["id"]}/artifacts?per_page=100', 'artifacts'):
            gh.api(f'{gh.base}/actions/artifacts/{artifact["id"]}', 'DELETE')

def main():
    repo = os.environ['GITHUB_REPOSITORY']
    gh = GitHub(repo)
    event = json.loads(Path(os.environ['GITHUB_EVENT_PATH']).read_text(encoding='utf-8'))
    requested = event['workflow_run']
    run = gh.api(f'{gh.base}/actions/runs/{requested["id"]}')
    if run['run_attempt'] != requested['run_attempt']:
        print('Run has been retried; waiting for its completion event.')
        return
    tag = archive_run(gh, run)
    summary = os.environ.get('GITHUB_STEP_SUMMARY')
    if tag and summary:
        with Path(summary).open('a', encoding='utf-8') as output:
            output.write(f'Latest successful build: https://github.com/{repo}/releases/tag/{tag}\n')


if __name__ == '__main__':
    main()
