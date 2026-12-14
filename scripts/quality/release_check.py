#!/usr/bin/env python3
"""Run repeatable release checks and preserve logs plus JSON/Markdown evidence."""
import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import platform
import re
import signal
import shutil
import subprocess
import sys
import time
import uuid

ROOT = Path(__file__).resolve().parents[2]
MANUAL = {
    'macOS': 'Signed sandbox package: permission bookmarks, Finder open, share sheet.',
    'Windows': 'Store install, native drops/UNC paths, WebView2 PDF/PNG and taskbar theme.',
    'Linux': 'Snap install/confinement, GTK window, Chinese fonts, local resources and native export.',
    'iOS': 'Real-device Files/iCloud import, sandbox restart, camera/photos, share sheet and PDF/PNG.',
    'Android': 'Real-device content URI, process recreation, camera/photos, share sheet and PDF pagination.',
}


def stop_process(process):
    """Stop the full check tree so timed-out native renderers do not linger."""
    if os.name == 'posix':
        try:
            os.killpg(process.pid, signal.SIGTERM)
        except ProcessLookupError:
            return
    else:
        subprocess.run(['taskkill', '/PID', str(process.pid), '/T', '/F'],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    try:
        process.wait(timeout=10)
    except subprocess.TimeoutExpired:
        if os.name == 'posix':
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
        else:
            process.kill()
        process.wait()


def run_step(name, command, folder, timeout, env):
    log = folder / f'{name}.log'
    started = time.monotonic()
    result = {'name': name, 'command': command, 'log': log.name}
    with log.open('w', encoding='utf-8') as stream:
        try:
            process = subprocess.Popen(command, cwd=ROOT, env=env, stdout=stream,
                                       stderr=subprocess.STDOUT, start_new_session=os.name == 'posix')
            try:
                code = process.wait(timeout=timeout)
                result.update(status='passed' if code == 0 else 'failed', exit_code=code)
            except subprocess.TimeoutExpired:
                stop_process(process)
                result.update(status='timed_out', exit_code=process.returncode)
            except KeyboardInterrupt:
                stop_process(process)
                raise
        except OSError as error:
            stream.write(f'{type(error).__name__}: {error}\n')
            result.update(status='failed', exit_code=None)
    result['seconds'] = round(time.monotonic() - started, 2)
    result['performance_samples'] = re.findall(r'PERF [^\r\n]+', log.read_text(encoding='utf-8', errors='replace'))
    return result


def write_report(folder, report):
    (folder / 'report.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    rows = ['# Marker release checks', '', f"Host: {report['host']}",
            f"Started (UTC): {report['started_utc']}",
            f"Result: **{report['status']}**", '',
            '| Check | Status | Seconds | Log |', '| --- | --- | ---: | --- |']
    for step in report['steps']:
        log = f"[{step['log']}]({step['log']})" if 'log' in step else step.get('reason', '')
        rows.append(f"| {step['name']} | {step['status']} | {step.get('seconds', '—')} | {log} |")
    rows += ['', '## Performance evidence', '',
             'Debug wall times are comparative measurements, not Release frame-rate guarantees.']
    samples = [sample for step in report['steps'] for sample in step.get('performance_samples', [])]
    rows += [''] + ([f'- `{sample}`' for sample in samples] if samples else ['No performance samples collected.'])
    rows += ['', '## Device acceptance still required', '',
             'Platform variants in Flutter tests do not replace native-device verification.', '']
    rows += [f'- **{name} — pending:** {task}' for name, task in MANUAL.items()]
    rows += ['', 'No store upload, release, VM boot or signing is performed by this command.', '']
    (folder / 'report.md').write_text('\n'.join(rows), encoding='utf-8')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--flutter', default=shutil.which('flutter'), help='Flutter executable')
    parser.add_argument('--performance', action='store_true', help='Opt into long-document Debug benchmarks')
    parser.add_argument('--native-macos', action='store_true', help='Run actual WKWebView PDF/PNG, layout and Mermaid checks')
    parser.add_argument('--timeout', type=int, default=1200, help='Per-check timeout in seconds')
    parser.add_argument('--output', type=Path, default=ROOT / 'build/release-quality')
    args = parser.parse_args()
    if not args.flutter:
        parser.error('Flutter not found; pass --flutter')
    if args.timeout <= 0:
        parser.error('--timeout must be positive')
    folder = args.output.expanduser().resolve() / (datetime.now().strftime('%Y%m%d-%H%M%S') + '-' + uuid.uuid4().hex[:6])
    folder.mkdir(parents=True)
    env = dict(os.environ, FLUTTER_SUPPRESS_ANALYTICS='true', PYTHONUTF8='1')
    sdk = Path(args.flutter).resolve().parent.parent
    env['FLUTTER_ROOT'] = str(sdk)
    dart = str(sdk / 'bin' / ('dart.bat' if os.name == 'nt' else 'dart'))
    plan = [
        ('dependencies', [args.flutter, 'pub', 'get', '--enforce-lockfile']),
        ('format', [dart, 'format', '--output=none', '--set-exit-if-changed', 'lib', 'test']),
        ('analyze', [args.flutter, 'analyze', '--no-pub']),
        ('flutter-regressions', [args.flutter, 'test', '--no-pub', '--concurrency=1']),
        ('packaging-regressions', [sys.executable, '-m', 'unittest', 'discover', '-s', 'scripts/tests', '-v']),
    ]
    if args.performance:
        plan.append(('long-document', [args.flutter, 'test', '--no-pub', '--dart-define=MARKER_PERFORMANCE=true', 'test/performance/long_document_performance_test.dart']))
    if args.native_macos and sys.platform == 'darwin':
        plan += [(name, ['bash', f'scripts/ci/{script}']) for name, script in [
            ('macos-native-export', 'test-macos-export.sh'),
            ('macos-native-mermaid', 'test-macos-mermaid.sh')]]
    report = {'started_utc': datetime.now(timezone.utc).isoformat(),
              'host': f'{platform.system()} {platform.release()} {platform.machine()}',
              'status': 'running', 'steps': []}
    print(f'Report folder: {folder}', flush=True)
    write_report(folder, report)
    try:
        for name, command in plan:
            print(f'Running {name}…', flush=True)
            step = run_step(name, command, folder, args.timeout, env)
            report['steps'].append(step)
            print(f"{name}: {step['status']} ({step['seconds']}s)", flush=True)
            write_report(folder, report)
            if name == 'dependencies' and step['status'] != 'passed':
                report['steps'] += [dict(name=n, status='skipped', reason='Dependency resolution failed') for n, _ in plan[1:]]
                break
        for name, enabled in [('long-document', args.performance), ('macos-native', args.native_macos and sys.platform == 'darwin')]:
            if not enabled:
                report['steps'].append(dict(name=name, status='skipped', reason='Not requested or unsupported host'))
        report['status'] = 'failed' if any(s['status'] in ('failed', 'timed_out') for s in report['steps']) else 'passed (device acceptance pending)'
    except KeyboardInterrupt:
        report['status'] = 'interrupted'
        raise
    finally:
        write_report(folder, report)
        print(f"Report: {folder / 'report.md'}", flush=True)
    return 1 if report['status'] == 'failed' else 0


if __name__ == '__main__':
    sys.exit(main())
