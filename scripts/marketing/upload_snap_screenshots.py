#!/usr/bin/env python3
"""Refresh Snap screenshots using the authenticated Snapcraft Python runtime.

Run with Snapcraft's bundled Python in the Ubuntu guest. Credentials remain in
its keyring. Defaults to a read-only comparison; --apply performs the update.
"""
import argparse
from contextlib import ExitStack
import hashlib
import json
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('images', type=Path)
    parser.add_argument('--apply', action='store_true')
    parser.add_argument('--backup', type=Path, required=True)
    args = parser.parse_args()
    paths = sorted(args.images.glob('*.png'))
    if len(paths) != 4:
        parser.error('Expected exactly four PNG screenshots')
    from craft_cli import emit, EmitterMode
    from snapcraft.store.client import StoreClientCLI
    emit.init(EmitterMode.QUIET, 'marker-store-media', 'Marker store screenshots')
    client = StoreClientCLI()
    base = 'https://dashboard.snapcraft.io/dev/api/snaps'
    response = client.request('GET', base + '/info/marker-document')
    response.raise_for_status()
    snap_id = response.json()['snap_id']
    url = f'{base}/{snap_id}/binary-metadata'
    response = client.request('GET', url)
    response.raise_for_status()
    previous = response.json()
    if not args.backup.exists():
        args.backup.write_text(json.dumps(previous, indent=2) + '\n', encoding='utf-8')
    hashes = [hashlib.sha256(p.read_bytes()).hexdigest() for p in paths]
    old_hashes = [item['hash'] for item in previous if item['type'] == 'screenshot']
    if old_hashes == hashes:
        print('Already current: four screenshots match in order.')
        return
    print(f'Existing screenshots: {len(old_hashes)}; new screenshots: {len(paths)}')
    if not args.apply:
        print('Read-only comparison; use --apply to upload.')
        return
    # Preserve every other media type, including icon and banner.
    info = [item for item in previous if item['type'] != 'screenshot']
    with ExitStack() as stack:
        files = {}
        for index, (path, digest) in enumerate(zip(paths, hashes)):
            key = f'screenshot_{index}'
            info.append(dict(key=key, type='screenshot', filename=path.name, hash=digest))
            files[key] = (path.name, stack.enter_context(path.open('rb')), 'image/png')
        response = client.request('PUT', url, data={'info': json.dumps(info)}, files=files)
        response.raise_for_status()
    response = client.request('GET', url)
    response.raise_for_status()
    actual = response.json()
    if [item['hash'] for item in actual if item['type'] == 'screenshot'] != hashes:
        raise RuntimeError('Uploaded screenshot hashes/order differ from local files')
    for item in previous:
        if item['type'] != 'screenshot' and not any(
            candidate['type'] == item['type'] and candidate['hash'] == item['hash']
            for candidate in actual
        ):
            raise RuntimeError('Existing non-screenshot media changed unexpectedly')
    print('Verified: four screenshots updated; existing icon/banner preserved.')


if __name__ == '__main__':
    main()
