#!/usr/bin/env python3
"""Package each store's deliverables inside its own platform folder."""
from pathlib import Path
import zipfile

BASE = Path(__file__).resolve().parents[2] / 'store-listings'
for platform in ('ios', 'macos', 'windows'):
    folder = BASE / platform
    name = 'Marker-Store-Import.zip' if platform == 'windows' else f'Marker-{platform}-AppStore.zip'
    with zipfile.ZipFile(folder / name, 'w', zipfile.ZIP_DEFLATED, compresslevel=4) as archive:
        root = folder / 'Marker-Store-Import' if platform == 'windows' else folder
        for path in sorted(root.rglob('*')):
            if path.is_file() and path.suffix != '.zip' and 'deliver' not in path.relative_to(root).parts and '.deliver-staging' not in path.relative_to(root).parts:
                archive.write(path, Path(root.name) / path.relative_to(root))
    print(folder / name)
