#!/usr/bin/env python3
"""Refresh screenshot delivery folders without regenerating store metadata."""
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2] / 'store-listings'
APPLE = {'zh-CN':'zh-Hans','zh-TW':'zh-Hant','en-US':'en-US','ja-JP':'ja','ko-KR':'ko','de-DE':'de-DE','fr-FR':'fr-FR','es-ES':'es-ES','pt-BR':'pt-BR','it-IT':'it','ru-RU':'ru','tr-TR':'tr','pl-PL':'pl','id-ID':'id'}


def copy(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists() and source.samefile(target):
        return
    shutil.copy2(source, target)


def main():
    count = 0
    for locale, apple in APPLE.items():
        for platform, profiles in {'ios':['ios-iphone','ios-ipad'],'macos':['macos']}.items():
            for profile in profiles:
                for kind in ['raw','artwork']:
                    sources = sorted((ROOT/'_screenshots-source'/kind/profile/locale).glob('*.png'))
                    if len(sources) != 4:
                        raise ValueError(f'Expected four screenshots: {profile}/{locale}/{kind}')
                    for source in sources:
                        copy(source, ROOT/platform/'screenshots'/kind/profile/apple/source.name)
                        if kind == 'artwork':
                            copy(source, ROOT/platform/'deliver/screenshots'/apple/f'{profile}-{source.name}')
                        count += 1
        for source in (ROOT/'_screenshots-source/artwork/windows'/locale).glob('*.png'):
            copy(source, ROOT/'windows/Marker-Store-Import/images'/locale/source.name)
            count += 1
    print(f'Refreshed {count} screenshots plus Apple deliver mirrors; metadata unchanged.')


if __name__ == '__main__':
    main()
