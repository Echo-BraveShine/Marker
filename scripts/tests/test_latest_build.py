import copy
import importlib.util
import io
import json
from pathlib import Path
import unittest
import zipfile

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('latest_build', ROOT / 'scripts/retain_latest_build.py')
latest = importlib.util.module_from_spec(spec)
spec.loader.exec_module(latest)


def marker(number, run_id, draft=False, kind='snap'):
    data = dict(kind=kind, workflow_id=7, run_id=run_id, number=number, attempt=1)
    return dict(id=run_id, tag_name=f'build-{kind}-{run_id}-1', draft=draft,
                body=f'{latest.MARKER}{json.dumps(data)} -->')


class FakeGitHub:
    repo = 'owner/Marker'
    base = 'repos/owner/Marker'

    def __init__(self):
        self.run = dict(id=20, workflow_id=7, run_number=2, run_attempt=1,
                        status='completed', conclusion='success', event='workflow_dispatch',
                        path='.github/workflows/ubuntu-store.yml', head_sha='abc',
                        head_repository=dict(full_name=self.repo))
        self.artifacts = [dict(id=i, name=f'marker-document-snap-{arch}',
                               expired=False, size_in_bytes=10)
                          for i, arch in [(1, 'x64'), (2, 'arm64')]]
        self.releases = [marker(1, 10), dict(id=100, tag_name='v1.0.2', draft=False, body='Stable')]
        self.assets = {}
        self.operations = []
        self.fail_upload = False
        self.corrupt = False
        self.missing_asset = False
        self.running = False
        stream = io.BytesIO()
        with zipfile.ZipFile(stream, 'w') as archive:
            archive.writestr('Marker.snap', 'package')
        self.zip = stream.getvalue()

    def pages(self, endpoint, key=None):
        if endpoint.endswith('/releases?per_page=100'):
            return copy.deepcopy(self.releases)
        if '/releases/' in endpoint:
            assets = [dict(id=i, name=name, size=len(data))
                      for i, (name, data) in enumerate(self.assets.items(), 1)]
            return assets[:-1] if self.missing_asset else assets
        if '/workflows/' in endpoint:
            return [self.run, dict(id=10, run_number=1, run_attempt=1,
                                  status='in_progress' if self.running else 'completed')]
        return copy.deepcopy(self.artifacts)

    def api(self, endpoint, method='GET', fields=None):
        self.operations.append((method, endpoint))
        if method == 'POST':
            release = dict(fields, id=20)
            self.releases.append(release)
            return release
        if method == 'PATCH':
            self.releases[-1].update(fields)
        return None

    def download(self, endpoint, path):
        if '/actions/artifacts/' in endpoint:
            path.write_bytes(self.zip)
        else:
            data = list(self.assets.values())[int(endpoint.split('/')[-1]) - 1]
            path.write_bytes(b'X' * len(data) if self.corrupt else data)

    def command(self, *args):
        self.operations.append(args)
        if args[:2] == ('release', 'upload'):
            if self.fail_upload:
                raise RuntimeError('upload failed')
            for filename in args[3:args.index('--clobber')]:
                path = Path(filename)
                self.assets[path.name] = path.read_bytes()
        if args[:2] == ('release', 'delete'):
            self.releases = [r for r in self.releases if r['tag_name'] != args[2]]


class LatestBuildTests(unittest.TestCase):
    def test_success_verifies_all_architectures_before_removing_previous(self):
        gh = FakeGitHub()
        self.assertEqual(latest.archive_run(gh, gh.run), 'build-snap-20-1')
        self.assertEqual({r['tag_name'] for r in gh.releases}, {'v1.0.2', 'build-snap-20-1'})
        self.assertEqual(set(gh.assets), {'marker-document-snap-x64.zip', 'marker-document-snap-arm64.zip', 'SHA256SUMS.txt'})
        publish = next(i for i, op in enumerate(gh.operations) if op[0] == 'PATCH')
        deletion = next(i for i, op in enumerate(gh.operations) if op[:2] == ('release', 'delete'))
        self.assertLess(publish, deletion)
        self.assertTrue(gh.releases[-1]['prerelease'])
        self.assertEqual(gh.releases[-1]['make_latest'], 'false')
        self.assertTrue(any(op[0] == 'DELETE' for op in gh.operations))

    def test_failures_keep_old_packages_and_artifacts(self):
        for failure in ['fail_upload', 'corrupt', 'missing_asset']:
            with self.subTest(failure=failure):
                gh = FakeGitHub()
                setattr(gh, failure, True)
                with self.assertRaises((RuntimeError, ValueError)):
                    latest.archive_run(gh, gh.run)
                self.assertTrue(any(r['tag_name'] == 'build-snap-10-1' for r in gh.releases))
                self.assertFalse(any(op[0] in ('DELETE', 'PATCH') for op in gh.operations))

    def test_incomplete_architecture_does_not_replace_old(self):
        gh = FakeGitHub()
        gh.artifacts.pop()
        with self.assertRaises(ValueError):
            latest.archive_run(gh, gh.run)
        self.assertFalse(gh.operations)

    def test_failed_cancelled_or_untrusted_run_is_ignored(self):
        for changes in [dict(conclusion='failure'), dict(conclusion='cancelled'),
                        dict(event='pull_request'), dict(head_repository=dict(full_name='other/Marker'))]:
            gh = FakeGitHub()
            gh.run.update(changes)
            self.assertIsNone(latest.archive_run(gh, gh.run))
            self.assertFalse(gh.operations)

    def test_late_completion_cannot_replace_newer_build(self):
        gh = FakeGitHub()
        gh.releases.append(marker(3, 30))
        self.assertIsNone(latest.archive_run(gh, gh.run))
        self.assertFalse(gh.operations)

    def test_active_runs_are_not_cleaned(self):
        gh = FakeGitHub()
        gh.running = True
        original = gh.pages
        def pages(endpoint, key=None):
            if '/runs/10/artifacts' in endpoint:
                raise AssertionError('Active run must not be inspected for deletion')
            return original(endpoint, key)
        gh.pages = pages
        latest.archive_run(gh, gh.run)

    def test_validation_only_self_hosted_run_keeps_last_package(self):
        gh = FakeGitHub()
        gh.run['path'] = '.github/workflows/self-hosted.yml'
        gh.artifacts = []
        self.assertIsNone(latest.archive_run(gh, gh.run))
        self.assertFalse(gh.operations)

    def test_retry_after_artifact_cleanup_uses_durable_archive(self):
        gh = FakeGitHub()
        latest.archive_run(gh, gh.run)
        gh.artifacts = []
        self.assertEqual(latest.archive_run(gh, gh.run), 'build-snap-20-1')
        self.assertEqual(len([r for r in gh.releases if r['tag_name'].startswith('build-')]), 1)

    def test_each_packaging_workflow_archives_its_complete_set(self):
        for path, (kind, names) in latest.SPECS.items():
            with self.subTest(path=path):
                gh = FakeGitHub()
                gh.run['path'] = path
                names = names or {'Marker-Microsoft-Store-x64-1.0.2.0'}
                gh.artifacts = [dict(id=i, name=name, expired=False, size_in_bytes=10)
                                for i, name in enumerate(names, 1)]
                latest.archive_run(gh, gh.run)
                self.assertTrue(any(r['tag_name'].startswith(f'build-{kind}-20-') for r in gh.releases))
                if kind != 'snap':
                    self.assertTrue(any(r['tag_name'] == 'build-snap-10-1' for r in gh.releases))

    def test_foreign_release_marker_cannot_claim_a_stable_tag(self):
        release = marker(1, 10)
        release['tag_name'] = 'v1.0.2'
        self.assertIsNone(latest.metadata(release))


if __name__ == '__main__':
    unittest.main()
