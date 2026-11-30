#!/usr/bin/env python3
"""Prepare strictly validated Fastlane deliver assets and an offline HTML review."""
import argparse
import html
import json
import os
import shutil
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FIELDS = {'name': 30, 'subtitle': 30, 'description': 4000,
          'promotional_text': 170, 'keywords': 100}
SIZES = {'ios-iphone': (2622, 1206), 'ios-ipad': (2752, 2064), 'macos': (2880, 1800)}
LOCALES = {'zh-Hans','zh-Hant','en-US','ja','ko','de-DE','fr-FR','es-ES','pt-BR','it','ru','tr','pl','id'}


def prepare(base, platform, release_notes=False):
    source = base / platform
    locales = {p.name for p in (source / 'metadata').iterdir() if p.is_dir()}
    if locales != LOCALES:
        raise ValueError(f'{platform}: expected all 14 Apple locales')
    out = source / 'deliver'
    # Only this generated staging directory is replaced on each invocation.
    stage = source / '.deliver-staging'
    if stage.exists():
        shutil.rmtree(stage)
    stage.mkdir()
    cards = []
    count = 0
    try:
        for locale in sorted(locales):
            metadata = stage / 'metadata' / locale
            screenshots = stage / 'screenshots' / locale
            metadata.mkdir(parents=True)
            screenshots.mkdir(parents=True)
            values = {}
            for field, limit in FIELDS.items():
                value = (source/'metadata'/locale/f'{field}.txt').read_text(encoding='utf-8').strip()
                length = len(value.encode('utf-8')) if field == 'keywords' else len(value)
                if not value or length > limit:
                    raise ValueError(f'{platform}/{locale}/{field}: {length}, limit {limit}')
                if field == 'keywords' and any(part != part.strip() or not part for part in value.split(',')):
                    raise ValueError(f'{locale}: invalid keyword separator')
                (metadata/f'{field}.txt').write_text(value+'\n', encoding='utf-8')
                values[field] = value
            if release_notes:
                shutil.copy2(source/'metadata'/locale/'release_notes.txt',metadata/'release_notes.txt')
            for variable, field in [('MARKER_SUPPORT_URL','support_url'),('MARKER_PRIVACY_URL','privacy_url')]:
                url = os.environ.get(variable)
                if url:
                    if not url.startswith('https://'):
                        raise ValueError(f'{variable} must be a public HTTPS URL')
                    (metadata/f'{field}.txt').write_text(url+'\n',encoding='utf-8')
            images = []
            for profile in (['ios-iphone','ios-ipad'] if platform == 'ios' else ['macos']):
                files = sorted((source/'screenshots/artwork'/profile/locale).glob('*.png'))
                if len(files) != 4:
                    raise ValueError(f'{platform}/{profile}/{locale}: expected four images')
                for image in files:
                    header = image.read_bytes()[:33]
                    if header[:8] != b'\x89PNG\r\n\x1a\n' or header[12:16] != b'IHDR':
                        raise ValueError(f'Invalid PNG: {image}')
                    size = struct.unpack('>II',header[16:24])
                    if size != SIZES[profile] or header[24:26] != bytes([8,2]):
                        raise ValueError(f'Incorrect size / opaque RGB mode: {image}, {size}')
                    name = f'{profile}-{image.name}'
                    target = screenshots/name
                    try:
                        os.link(image,target)
                    except OSError:
                        shutil.copy2(image,target)
                    images.append(f'screenshots/{locale}/{name}')
                    count += 1
            cards.append('<section><h2>'+html.escape(locale)+'</h2>'+''.join(
                '<h3>'+field+'</h3><pre>'+html.escape(value)+'</pre>' for field,value in values.items())+
                '<div class="shots">'+''.join('<a href="'+image+'"><img loading="lazy" src="'+image+'"></a>' for image in images)+'</div></section>')
        (stage/'review.html').write_text('<!doctype html><meta charset="utf-8"><title>Marker '+platform+' · review</title><style>body{max-width:1100px;margin:40px auto;padding:20px;background:#f4f8f7;color:#153e3b;font:16px system-ui}section{background:white;border:1px solid #d5e5e1;border-radius:14px;padding:24px;margin:24px 0}pre{white-space:pre-wrap;font:inherit}.shots{display:grid;grid-template-columns:1fr 1fr;gap:12px}img{width:100%}h3{color:#087f82}</style><h1>Marker · '+platform+'</h1><p>Offline review only · 14 languages · '+str(count)+' screenshots</p>'+''.join(cards),encoding='utf-8')
        (stage/'manifest.json').write_text(json.dumps({'platform':platform,'locales':sorted(locales),'screenshots':count,'include_release_notes':release_notes},indent=2)+'\n')
        if out.exists():
            shutil.rmtree(out)
        stage.rename(out)
    except BaseException:
        shutil.rmtree(stage,ignore_errors=True)
        raise
    return out, count


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--platform', choices=['ios','macos','all'],default='all')
    parser.add_argument('--include-release-notes',action='store_true')
    args = parser.parse_args()
    for platform in (['ios','macos'] if args.platform == 'all' else [args.platform]):
        folder,count = prepare(ROOT/'store-listings',platform,args.include_release_notes)
        print(f'PASS: {platform}: 14 languages / {count} screenshots; {folder / "review.html"}')


if __name__ == '__main__':
    main()
