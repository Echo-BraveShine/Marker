#!/usr/bin/env python3
"""Build local source in Parallels guests, returning Store packages to macOS."""
import argparse
import base64
import hashlib
import json
import os
import re
from pathlib import Path, PurePosixPath, PureWindowsPath
import shutil
import subprocess
import sys
import uuid
import zipfile

ROOT = Path(__file__).resolve().parents[2]
# Deliberately exclude credentials, signing keys, .git, caches and existing builds.
INPUTS = ['lib', 'assets', 'windows', 'linux', 'scripts', '.github/release',
          'pubspec.yaml', 'pubspec.lock', '.fvmrc', 'analysis_options.yaml', 'test',
          'third_party', 'packages', 'snap', 'docs/MICROSOFT_STORE.md']
EXCLUDED = {'ephemeral', '.dart_tool', '__pycache__', '.git', 'build', 'keys',
            '.gradle', 'local.properties', 'key.properties'}


def snapshot(destination):
    with zipfile.ZipFile(destination, 'w', zipfile.ZIP_DEFLATED) as archive:
        for item in INPUTS:
            source = ROOT / item
            if not source.exists():
                continue
            paths = source.rglob('*') if source.is_dir() else [source]
            for path in paths:
                relative = path.relative_to(ROOT)
                if relative.parts[:2] == ('snap', 'local'):
                    continue
                if any(part in EXCLUDED for part in relative.parts):
                    continue
                if path.is_symlink():
                    raise ValueError(f'Source symlink needs review: {relative}')
                if path.is_file():
                    archive.write(path, relative.as_posix())


def windows_command(stage, flutter, checks=False, portable=False):
    # prlctl serializes argv for CreateProcess. Do not pass UNC paths through
    # its quoting layer: transport the PowerShell program as UTF-16 base64.
    def literal(value):
        return "'" + str(value).replace("'", "''") + "'"
    script = "\n".join([
        "try {",
        "$ErrorActionPreference = 'Stop'",
        "$ProgressPreference = 'SilentlyContinue'",
        "[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)",
        "$OutputEncoding = [Console]::OutputEncoding",
        "$stage = " + literal(stage),
        "$worker = Join-Path $stage 'windows.ps1'",
        "if (-not (Test-Path -LiteralPath $worker -PathType Leaf)) { "
        "throw ('Cannot access Mac shared folder: ' + $stage + "
        "'. Check Parallels Tools / Home sharing or set --guest-shared-root.') }",
        "& $worker -Stage $stage -Flutter " + literal(flutter) +
        (" -Checks" if checks else "") + (" -Portable" if portable else ""),
        "} catch { [Console]::Error.WriteLine($_.Exception.Message); exit 1 }",
    ])
    return ['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass',
            '-OutputFormat', 'Text', '-EncodedCommand', base64.b64encode(script.encode('utf-16-le')).decode('ascii')]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('target', choices=['windows', 'linux'])
    parser.add_argument('--vm', help='Parallels VM name or UUID')
    parser.add_argument('--start', action='store_true', help='Start VM if stopped; never stops it automatically')
    parser.add_argument('--shared-root', type=Path, default=None, help='Mac shared directory; default detects an existing writable share')
    parser.add_argument('--guest-shared-root', help='Matching guest mount, defaults to Home share')
    parser.add_argument('--linux-container', help='Existing Ubuntu 24.04 LXD container inside the Linux VM')
    parser.add_argument('--flutter', help='Flutter executable inside guest')
    parser.add_argument('--portable', action='store_true', help='Build portable bundle instead of Store package')
    parser.add_argument('--checks', action='store_true', help='Also run analyze and tests')
    parser.add_argument('--prepare-only', action='store_true', help='Create input snapshot without contacting VM')
    args = parser.parse_args()
    vm = args.vm or ('Windows 11' if args.target == 'windows' else 'Ubuntu')
    detected_guest = None
    if args.shared_root is not None:
        shared = args.shared_root.expanduser().resolve()
    elif args.prepare_only:
        shared = Path.home()
    else:
        info = subprocess.check_output(['prlctl', 'list', vm, '-i'], text=True)
        section = info.split('Host Shared Folders:', 1)[-1].split('Host defined sharing:', 1)[0]
        shares = re.findall(r"^  (.+?) \(\+\) path='([^']+)' mode='rw'", section, re.M)
        shares.sort(key=lambda item: (item[0] != 'MarkerValidation', item[0] != 'Home'))
        if not shares:
            parser.error('No writable host share found. Enable a folder share in Parallels or pass --shared-root and --guest-shared-root.')
        name, host = shares[0]
        shared = Path(host).expanduser().resolve()
        detected_guest = str(PureWindowsPath(r'\\Mac') / name) if args.target == 'windows' else '/media/psf/' + name
    if not shared.is_dir():
        parser.error('shared-root must exist and already be shared with the VM')
    run = shared / '.marker-vm-builds' / uuid.uuid4().hex
    run.mkdir(parents=True)
    snapshot(run / 'source.zip')
    worker = ROOT / 'scripts/parallels' / ('windows.ps1' if args.target == 'windows' else 'linux.sh')
    shutil.copy2(worker, run / worker.name)
    if args.linux_container:
        if args.target != 'linux':
            parser.error('--linux-container requires linux target')
        shutil.copy2(ROOT / 'scripts/parallels/linux-container.sh', run / 'linux-container.sh')
    print(f'Build staging and logs: {run}', flush=True)
    if args.prepare_only:
        return
    if not shutil.which('prlctl'):
        parser.error('prlctl not found; install Parallels Desktop CLI')
    vm = args.vm or ('Windows 11' if args.target == 'windows' else 'Ubuntu')
    inventory = json.loads(subprocess.check_output(['prlctl', 'list', '-a', '-j'], text=True))
    machine = next((entry for entry in inventory if vm.strip('{}') in (entry.get('name'), entry.get('uuid'))), None)
    if machine is None:
        parser.error('VM not found; run prlctl list -a')
    if machine.get('status') != 'running':
        if not args.start:
            parser.error('VM is stopped. Add --start to allow starting it.')
        subprocess.run(['prlctl', 'start', vm], check=True)
    path_type = PureWindowsPath if args.target == 'windows' else PurePosixPath
    guest_root = args.guest_shared_root or detected_guest or (r'\\Mac\Home' if args.target == 'windows' else '/media/psf/Home')
    guest = str(path_type(guest_root).joinpath(*run.relative_to(shared).parts))
    if args.target == 'windows':
        command = windows_command(guest,
            args.flutter or r'C:\MarkerValidation\flutter-x64\bin\flutter.bat',
            checks=args.checks, portable=args.portable)
    else:
        command = ['bash', str(PurePosixPath(guest) / worker.name), guest,
                   args.flutter or '', '1' if args.checks else '0', 'portable' if args.portable else 'store']
    if args.linux_container:
        command = ['bash', str(PurePosixPath(guest) / 'linux-container.sh'), guest,
                   args.linux_container, '1' if args.checks else '0',
                   'portable' if args.portable else 'store']
    with (run / 'guest.log').open('w', encoding='utf-8') as log:
        process = subprocess.Popen(['prlctl', 'exec', vm, *([] if args.linux_container else ['--current-user']), *command],
                                   stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors='replace')
        for line in process.stdout:
            log.write(line)
            log.flush()
            try:
                print(line, end='', flush=True)
            except (BlockingIOError, BrokenPipeError):
                pass  # Full output remains available in guest.log.
        code = process.wait()
    if code:
        sys.exit(f'Guest build failed ({code}); see {run}/guest.log. No artifact reported as successful.')
    artifacts = list((run / 'output').glob('*'))
    if not artifacts or any(not file.is_file() or file.stat().st_size == 0 for file in artifacts):
        sys.exit('Guest returned no complete artifacts')
    destination = ROOT / 'dist' / 'local-vm' / args.target / ('portable' if args.portable else 'store') / run.name
    destination.mkdir(parents=True)
    for file in artifacts:
        shutil.copy2(file, destination / file.name)
    checksums = []
    for file in sorted(destination.iterdir()):
        if file.is_file():
            with file.open('rb') as stream:
                checksums.append(f'{hashlib.file_digest(stream, "sha256").hexdigest()}  {file.name}\n')
    (destination / 'SHA256SUMS.txt').write_text(''.join(checksums), encoding='utf-8')
    print(f'Artifacts ready: {destination}')


if __name__ == '__main__':
    main()
