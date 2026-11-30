#!/usr/bin/env python3
"""Ad-hoc sign modified Flutter bundles from their innermost code outward."""
import argparse
from pathlib import Path
import subprocess

MACH_O = {bytes.fromhex(value) for value in (
    'feedface', 'cefaedfe', 'feedfacf', 'cffaedfe',
    'cafebabe', 'bebafeca', 'cafebabf', 'bfbafeca')}


def signing_order(app):
    binaries, bundles = [], []
    for path in app.rglob('*'):
        if path.is_symlink():
            continue
        if path.is_file():
            with path.open('rb') as stream:
                if stream.read(4) in MACH_O:
                    binaries.append(path)
        elif path.suffix in {'.framework', '.app', '.xpc', '.appex'}:
            bundles.append(path)
    # Seal every executable before its enclosing framework/app resource seal.
    return (sorted(binaries, key=str) +
            sorted(bundles, key=lambda p: (-len(p.parts), str(p))) + [app])


def sign(app):
    for path in signing_order(app):
        print(f'Signing {path}', flush=True)
        subprocess.run(['codesign', '--force', '--sign', '-',
                        '--preserve-metadata=entitlements', str(path)], check=True)
    subprocess.run(['codesign', '--verify', '--deep', '--strict', '--verbose=2',
                    str(app)], check=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('app', type=Path)
    args = parser.parse_args()
    if not args.app.is_dir() or args.app.suffix != '.app':
        parser.error('Expected an existing .app bundle')
    sign(args.app)
