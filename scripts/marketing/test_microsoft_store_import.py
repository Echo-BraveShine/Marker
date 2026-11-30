"""Test template preservation and root-relative image paths without account access."""
import csv
import importlib.util
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

spec = importlib.util.spec_from_file_location('store_import', Path(__file__).with_name('build_microsoft_store_import.py'))
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class ImportTests(unittest.TestCase):
    def test_preserves_field_ids_and_omits_unrelated_rows(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            for locale in module.LOCALES:
                listing = root / 'store-listings/windows/microsoft-store' / locale
                listing.mkdir(parents=True)
                (listing / 'description.txt').write_text('说明\nDescription', encoding='utf-8')
                (listing / 'short-description.txt').write_text('Short', encoding='utf-8')
                images = root / 'store-listings/_screenshots-source/artwork/windows' / locale
                images.mkdir(parents=True)
                for scene in module.SCENES:
                    (images / f'{scene}.png').write_bytes(b'fixture')
            template = root / 'official.csv'
            fields = ['Title', 'Description', 'ShortDescription', *[f'DesktopScreenshot{i}' for i in range(1, 5)], 'ReleaseNotes']
            with template.open('w', encoding='utf-8-sig', newline='') as stream:
                writer = csv.writer(stream)
                writer.writerow(['Field', 'ID', 'Type (类型)', 'default', 'zh-hans', 'zh-hant'])
                writer.writerows([field, str(i + 123), 'Text', 'original'] for i, field in enumerate(fields))
            with patch.object(module, 'ROOT', root), patch('sys.argv', ['builder', '--template', str(template)]):
                module.main()
            out = root / 'store-listings/windows/Marker-Store-Import'
            with (out / 'listings.csv').open(encoding='utf-8-sig', newline='') as stream:
                rows = list(csv.DictReader(stream))
            self.assertEqual(len(rows), 7)
            self.assertTrue(all(r['Type (类型)'] == 'Text' for r in rows))
            self.assertNotIn('zh-cn', rows[0])
            self.assertNotIn('zh-tw', rows[0])
            self.assertEqual([r['ID'] for r in rows], [str(i + 123) for i in range(7)])
            self.assertTrue(all(r['default'] == 'original' for r in rows))
            image_row = next(r for r in rows if r['Field'] == 'DesktopScreenshot1')
            for locale in module.LOCALES:
                self.assertTrue((out.parent / image_row[{'zh-CN': 'zh-hans', 'zh-TW': 'zh-hant'}.get(locale, locale.lower())]).is_file())
            self.assertEqual(len(list(out.glob('*.csv'))), 1)


if __name__ == '__main__':
    unittest.main()
