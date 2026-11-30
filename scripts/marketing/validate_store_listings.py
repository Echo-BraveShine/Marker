#!/usr/bin/env python3
"""Validate localized Store descriptions and refresh their content manifest."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / 'store-listings/windows/microsoft-store'
LANGUAGES = {
    'zh-CN': ('简体中文', 'zh-Hans'), 'zh-TW': ('繁體中文', 'zh-Hant'),
    'en-US': ('English', 'en'), 'ja-JP': ('日本語', 'ja'), 'ko-KR': ('한국어', 'ko'),
    'de-DE': ('Deutsch', 'de'), 'fr-FR': ('Français', 'fr'), 'es-ES': ('Español', 'es'),
    'pt-BR': ('Português (Brasil)', 'pt-BR'), 'it-IT': ('Italiano', 'it'),
    'ru-RU': ('Русский', 'ru'), 'tr-TR': ('Türkçe', 'tr'),
    'pl-PL': ('Polski', 'pl'), 'id-ID': ('Bahasa Indonesia', 'id'),
}
REQUIRED = ('Marker Document', 'Markdown', 'PDF', 'PNG', 'HTML', 'Mermaid',
            'Microsoft Edge WebView2 Runtime', '2004', '19041', 'x64')


def main():
    assert {p.name for p in BASE.iterdir() if p.is_dir()} == set(LANGUAGES)
    records = []
    for locale, (name, app_tag) in LANGUAGES.items():
        folder = BASE / locale
        description = (folder / 'description.txt').read_text(encoding='utf-8').strip()
        short = (folder / 'short-description.txt').read_text(encoding='utf-8').strip()
        assert description.count('• ') == 8, (locale, 'feature count')
        assert 0 < len(short) <= 80, (locale, 'short description length')
        assert '\ufffd' not in description + short, (locale, 'replacement glyph')
        for token in REQUIRED:
            assert token in description, (locale, token)
        records.append({
            'locale': locale, 'language': name, 'app_language': app_tag,
            'description': f'microsoft-store/{locale}/description.txt',
            'short_description': f'microsoft-store/{locale}/short-description.txt',
            'description_characters': len(description),
            'short_description_characters': len(short),
        })
    manifest = {'product_name': 'Marker Document', 'store': 'Microsoft Store',
                'source_locale': 'zh-CN', 'generated_date': '2026-11-30',
                'translation_method': 'Assistant translation draft; structural validation; no claim of full native-language review',
                'languages': records}
    (ROOT / 'store-listings/windows/manifest.json').write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print('PASS: 14 locales / 28 UTF-8 descriptions; eight features and required terms in every locale.')


if __name__ == '__main__':
    main()
