#!/usr/bin/env python3
"""Prepare localized assets; fill an official Partner Center CSV without inventing IDs."""
import argparse
import csv
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LOCALES = list(json.loads(Path(__file__).with_name('screenshot_copy.json').read_text(encoding='utf-8')))
SCENES = ['01-writing', '02-dark', '03-preview', '04-export']


def values(locale):
    source = ROOT / 'store-listings/windows/microsoft-store' / locale
    return {
        'Title': 'Marker Document',
        'Description': (source / 'description.txt').read_text(encoding='utf-8').strip(),
        'ShortDescription': (source / 'short-description.txt').read_text(encoding='utf-8').strip(),
        **{f'DesktopScreenshot{i + 1}': f'Marker-Store-Import/images/{locale}/{scene}.png'
           for i, scene in enumerate(SCENES)},
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--template', type=Path, help='Unmodified CSV exported by Partner Center')
    args = parser.parse_args()
    out = ROOT / 'store-listings/windows/Marker-Store-Import'
    out.mkdir(parents=True, exist_ok=True)
    for locale in LOCALES:
        destination = out / 'images' / locale
        destination.mkdir(parents=True, exist_ok=True)
        for scene in SCENES:
            source = ROOT / 'store-listings/_screenshots-source/artwork/windows' / locale / f'{scene}.png'
            if not source.is_file():
                raise SystemExit(f'Missing screenshot: {source}')
            shutil.copy2(source, destination / source.name)
    # This review table is intentionally outside the import folder: it has no
    # product-specific field IDs and must never be mistaken for an upload CSV.
    with (out.parent / 'microsoft-store-content-review.csv').open('w', encoding='utf-8-sig', newline='') as stream:
        writer = csv.writer(stream)
        writer.writerow(['Locale', 'Title', 'Description', 'ShortDescription', *[f'DesktopScreenshot{i}' for i in range(1, 5)]])
        for locale in LOCALES:
            writer.writerow([locale, *values(locale).values()])
    if not args.template:
        print(f'Prepared {len(LOCALES)} languages / {len(LOCALES) * 4} screenshots. Official template required for import CSV.')
        return
    with args.template.open(encoding='utf-8-sig', newline='') as stream:
        reader = csv.DictReader(stream)
        headers = reader.fieldnames or []
        rows = list(reader)
    type_headers = [header for header in headers if header == 'Type' or header.startswith('Type (')]
    if not {'Field', 'ID', 'default'} <= set(headers) or len(type_headers) != 1:
        raise SystemExit('Expected the official MSIX export with Field, ID, Type and default columns.')
    by_field = {row['Field']: row for row in rows}
    required = {'Title', 'Description', *[f'DesktopScreenshot{i}' for i in range(1, 5)]}
    if required - set(by_field):
        raise SystemExit(f'Official template is missing required rows: {sorted(required - set(by_field))}')
    # Emit only changed rows. Microsoft documents that omitted rows remain intact;
    # this avoids clearing existing logos, trailers, release notes or other text.
    selected = [row.copy() for row in rows if row['Field'] in values(LOCALES[0])]
    existing_languages = {header.lower(): header for header in headers}
    store_locales = {'zh-CN': 'zh-hans', 'zh-TW': 'zh-hant'}
    languages = [existing_languages.get(store_locales.get(locale, locale.lower()), store_locales.get(locale, locale.lower())) for locale in LOCALES]
    for row in selected:
        for locale, language in zip(LOCALES, languages):
            row[language] = values(locale)[row['Field']]
    output_headers = [*headers, *[language for language in languages if language not in headers]]
    with (out / 'listings.csv').open('w', encoding='utf-8-sig', newline='') as stream:
        writer = csv.DictWriter(stream, fieldnames=output_headers)
        writer.writeheader()
        writer.writerows(selected)
    print(f'Created {out / "listings.csv"}; original Field/ID/Type preserved. Select Import folder in Partner Center.')


if __name__ == '__main__':
    main()
