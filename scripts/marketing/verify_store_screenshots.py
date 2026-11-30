#!/usr/bin/env python3
"""Validate delivered store PNG dimensions, color mode, size and completeness."""
from pathlib import Path
from PIL import Image
from compose_store_screenshots import PROFILES, COPY

ROOT = Path(__file__).resolve().parents[2] / 'store-listings/_screenshots-source'
count = 0
for group in ('raw', 'artwork'):
    for profile, size in PROFILES.items():
        for language in COPY:
            files = sorted((ROOT / group / profile / language).glob('*.png'))
            assert len(files) == 4, (group, profile, language, len(files))
            for file in files:
                with Image.open(file) as image:
                    assert image.format == 'PNG', file
                    assert image.mode == 'RGB', (file, image.mode)
                    assert image.size == size, (file, image.size, size)
                    image.verify()
                assert file.stat().st_size < 8 * 1024 * 1024, file
                count += 1
print(f'PASS: {count} PNGs; exact dimensions, opaque RGB, <8MB each; 4 scenes per platform/language.')
