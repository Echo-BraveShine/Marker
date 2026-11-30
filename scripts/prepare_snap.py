#!/usr/bin/env python3
"""Stage an existing release bundle and derive Snap version from pubspec."""
import argparse
from pathlib import Path
import re
import shutil


def prepare(root, architecture):
    text = (root / 'pubspec.yaml').read_text(encoding='utf-8')
    match = re.search(r'^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$', text, re.M)
    if not match:
        raise ValueError('Expected a stable pubspec version, such as 1.0.0+1')
    bundle = root / f'build/linux/{architecture}/release/bundle'
    for relative in ['marker', 'lib/libapp.so', 'data/icudtl.dat',
                     'data/flutter_assets/assets/fonts/NotoSansSC.ttf']:
        if not (bundle / relative).is_file():
            raise ValueError(f'Missing release file: {relative}')
    staged = root / 'snap/local/bundle'
    if staged.exists():
        shutil.rmtree(staged)
    shutil.copytree(bundle, staged, symlinks=True)
    recipe = root / 'snap/snapcraft.yaml'
    content = recipe.read_text(encoding='utf-8')
    version = f'{match[1]}+{match[2]}'
    content, count = re.subn(r'^version:.*$', f"version: '{version}'", content, flags=re.M)
    if count != 1:
        raise ValueError('Expected one Snap version field')
    recipe.write_text(content, encoding='utf-8')
    return version


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--architecture', choices=['x64', 'arm64'], required=True)
    args = parser.parse_args()
    print(prepare(Path(__file__).resolve().parents[1], args.architecture))
