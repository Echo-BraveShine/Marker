#!/usr/bin/env python3
"""Build/reuse Store packages, validate them, and collect release evidence on Mac."""
import argparse
from datetime import datetime, timezone
import hashlib
import importlib.util
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import uuid

ROOT = Path(__file__).resolve().parents[2]


def digest(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def versions(root):
    source = (root / 'pubspec.yaml').read_text(encoding='utf-8-sig')
    match = re.search(r'^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$', source, re.M)
    if not match:
        raise ValueError('Expected stable pubspec version with build number')
    spec = importlib.util.spec_from_file_location('marker_windows_store', root / 'scripts/windows_store.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return match[1] + '+' + match[2], module.version_from_pubspec(root / 'pubspec.yaml')


def check_source_checksums(folder):
    checksum_file = folder / 'SHA256SUMS.txt'
    if not checksum_file.is_file():
        raise ValueError(f'Missing build checksums: {checksum_file}')
    verified = set()
    for line in checksum_file.read_text(encoding='utf-8').splitlines():
        expected, name = line.split('  ', 1)
        if Path(name).name != name or not re.fullmatch(r'[0-9a-f]{64}', expected):
            raise ValueError('Invalid checksum entry')
        path = folder / name
        if digest(path) != expected:
            # Windows checksum sidecars can be normalized to LF on Mac. Only
            # tolerate this exact text conversion; binary packages stay strict.
            data = path.read_bytes()
            normalized = data.replace(b'\r\n', b'\n')
            if (path.suffix != '.sha256' or hashlib.sha256(
                    normalized.replace(b'\n', b'\r\n')).hexdigest() != expected):
                raise ValueError(f'Artifact checksum mismatch: {name}')
            inner_hash, inner_name = normalized.decode('ascii').strip().split('  ', 1)
            if Path(inner_name).name != inner_name or digest(folder / inner_name) != inner_hash:
                raise ValueError(f'Invalid package checksum sidecar: {name}')
        verified.add(name)
    return verified


def inspect_snap(package, vm):
    # Inspect the actual squashfs metadata, never trust only its filename/sidecar.
    if shutil.which('unsquashfs'):
        command = ['unsquashfs', '-cat', str(package), 'meta/snap.yaml']
        return subprocess.check_output(command, text=True)
    if not vm:
        raise ValueError('Snap inspection needs unsquashfs or --snap-vm Ubuntu')
    shared = ROOT / 'build/vm-validation/release-inspection'
    shared.mkdir(parents=True, exist_ok=True)
    staged = shared / (uuid.uuid4().hex + '.snap')
    shutil.copy2(package, staged)
    try:
        return subprocess.check_output(['prlctl', 'exec', vm, '/usr/bin/unsquashfs',
            '-cat', '/media/psf/MarkerValidation/release-inspection/' + staged.name,
            'meta/snap.yaml'], text=True, timeout=120)
    finally:
        staged.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--target', choices=['windows', 'linux', 'both'], default='both')
    parser.add_argument('--windows-artifacts', type=Path, help='Reuse an explicit successful Windows build folder')
    parser.add_argument('--linux-artifacts', type=Path, help='Reuse an explicit successful Linux build folder')
    parser.add_argument('--windows-vm', default='Windows 11')
    parser.add_argument('--linux-vm', default='Ubuntu')
    parser.add_argument('--linux-container', default='marker-build-2404')
    parser.add_argument('--snap-vm', default='Ubuntu', help='VM used only to inspect Snap metadata if local unsquashfs is missing')
    parser.add_argument('--flutter', default=shutil.which('flutter'))
    parser.add_argument('--quality-report', type=Path, help='Reuse an explicit completed release_check report.json (not proof of current-source equivalence)')
    parser.add_argument('--skip-quality', action='store_true', help='Package only; report remains marked quality pending')
    args = parser.parse_args()
    if args.skip_quality and args.quality_report:
        parser.error('--skip-quality and --quality-report cannot be combined')
    version, windows_version = versions(ROOT)
    output = ROOT / 'dist/release-ready' / (version + '-' + uuid.uuid4().hex[:8])
    output.mkdir(parents=True)
    report = dict(version=version, windows_version=windows_version,
                  created_utc=datetime.now(timezone.utc).isoformat(), status='running',
                  quality='pending', screenshots='pending', packages=[],
                  store_upload='not performed', device_acceptance='pending')
    def command(name, argv):
        print(f'Running {name}…', flush=True)
        with (output / f'{name}.log').open('w', encoding='utf-8') as stream:
            subprocess.run(argv, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT, check=True)
    try:
        if args.quality_report:
            existing = json.loads(args.quality_report.read_text(encoding='utf-8'))
            if existing.get('status') != 'passed (device acceptance pending)':
                raise ValueError('Only a completed successful quality report can be reused')
            report['quality'] = 'passed in explicit prior report; current-source equivalence not asserted'
            report['quality_report'] = str(args.quality_report.resolve())
            shutil.copytree(args.quality_report.resolve().parent, output / 'quality')
        elif not args.skip_quality:
            if not args.flutter:
                raise ValueError('Flutter not found; pass --flutter')
            argv = [sys.executable, 'scripts/quality/release_check.py', '--performance',
                    '--flutter', args.flutter, '--output', str(output / 'quality')]
            if sys.platform == 'darwin':
                argv.append('--native-macos')
            command('quality', argv)
            report['quality'] = 'passed; device acceptance pending'
        command('screenshots', [sys.executable, 'scripts/marketing/verify_store_screenshots.py'])
        report['screenshots'] = 'passed'
        for target in (['windows', 'linux'] if args.target == 'both' else [args.target]):
            folder = getattr(args, target + '_artifacts')
            reused = folder is not None
            if folder is None:
                vm = getattr(args, target + '_vm')
                argv = [sys.executable, 'scripts/parallels/build.py', target, '--vm', vm, '--start']
                if target == 'linux':
                    argv += ['--linux-container', args.linux_container]
                command(target + '-build', argv)
                text = (output / f'{target}-build.log').read_text(encoding='utf-8')
                match = re.search(r'^Artifacts ready: (.+)$', text, re.M)
                if not match:
                    raise ValueError(f'{target} build returned no artifact folder')
                folder = Path(match[1])
            folder = folder.expanduser().resolve()
            checked = check_source_checksums(folder)
            packages = list(folder.glob('*.msix' if target == 'windows' else '*.snap'))
            if len(packages) != 1 or packages[0].name not in checked:
                raise ValueError(f'Expected exactly one checksummed {target} Store package')
            package = packages[0]
            if target == 'windows':
                command('windows-verify', [sys.executable, 'scripts/windows_store.py',
                    '--version', windows_version, '--verify', str(package)])
                architecture = 'x64'
            else:
                metadata = inspect_snap(package, args.snap_vm)
                (output / 'snap-metadata.yaml').write_text(metadata, encoding='utf-8')
                for expected in ['name: marker-document', f'version: {version}',
                                 'base: core24', 'confinement: strict']:
                    if expected not in metadata.splitlines():
                        raise ValueError(f'Snap metadata mismatch: {expected}')
                arch = re.search(r'^architectures:\s*\n- (arm64|amd64)\s*$', metadata, re.M)
                if not arch:
                    raise ValueError('Unsupported Snap architecture')
                architecture = arch[1]
            destination = output / target / package.name
            destination.parent.mkdir()
            shutil.copy2(package, destination)
            report['packages'].append(dict(platform=target, architecture=architecture,
                file=str(destination.relative_to(output)), bytes=destination.stat().st_size,
                sha256=digest(destination), source=str(package), reused=reused,
                provenance='Explicit existing build; current-source equivalence not asserted' if reused else 'Built from current working tree'))
        report['status'] = 'validated packages; quality pending' if args.skip_quality else 'validated packages; device acceptance pending'
        (output / 'SHA256SUMS.txt').write_text(''.join(f"{p['sha256']}  {p['file']}\n" for p in report['packages']), encoding='utf-8')
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        report.update(status='failed', error=str(error))
        print(str(error), file=sys.stderr)
    finally:
        (output / 'release.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        lines = ['# Marker release preparation', '', f"Version: {version}", f"Status: {report['status']}",
                 f"Quality: {report['quality']}", f"Screenshots: {report['screenshots']}", '',
                 'Store upload: not performed. Device acceptance: pending.', '']
        for p in report['packages']:
            lines += [f"- [{p['file']}]({p['file']}) — {p['architecture']}; reused={p['reused']}"]
        if 'error' in report:
            lines += ['', 'Error: ' + report['error']]
        (output / 'release.md').write_text('\n'.join(lines) + '\n', encoding='utf-8')
        print(f'Release report: {output / "release.md"}', flush=True)
    return 1 if report['status'] == 'failed' else 0


if __name__ == '__main__':
    sys.exit(main())
