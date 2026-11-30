import importlib.util
import json
import struct
import tempfile
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location('prepare_deliver', Path(__file__).with_name('prepare_deliver.py'))
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class PrepareTests(unittest.TestCase):
    def fixture(self, base):
        for locale in module.LOCALES:
            metadata = base/'ios/metadata'/locale
            metadata.mkdir(parents=True)
            for field in [*module.FIELDS, 'release_notes']:
                (metadata/f'{field}.txt').write_text('sample',encoding='utf-8')
            for profile in ['ios-iphone','ios-ipad']:
                images=base/'ios/screenshots/artwork'/profile/locale
                images.mkdir(parents=True)
                width,height=module.SIZES[profile]
                header=b'\x89PNG\r\n\x1a\n'+struct.pack('>I',13)+b'IHDR'+struct.pack('>II',width,height)+bytes([8,2,0,0,0])+b'\0'*4
                for index in range(4):
                    (images/f'{index}.png').write_bytes(header)

    def test_devices_are_flattened_without_collision_and_first_release_notes_omitted(self):
        with tempfile.TemporaryDirectory() as temporary:
            base=Path(temporary)
            self.fixture(base)
            out,count=module.prepare(base,'ios')
            self.assertEqual(count,112)
            self.assertEqual(len(list((out/'screenshots/en-US').glob('*.png'))),8)
            self.assertFalse((out/'metadata/en-US/release_notes.txt').exists())
            self.assertEqual((out/'metadata/en-US/name.txt').read_text().strip(), 'sample')
            self.assertTrue((out/'review.html').is_file())
            module.prepare(base,'ios',release_notes=True)
            self.assertTrue((out/'metadata/en-US/release_notes.txt').exists())

    def test_bad_size_does_not_replace_previous_valid_stage(self):
        with tempfile.TemporaryDirectory() as temporary:
            base=Path(temporary)
            self.fixture(base)
            out,_=module.prepare(base,'ios')
            before=(out/'manifest.json').read_text()
            image=next((base/'ios/screenshots/artwork/ios-iphone/en-US').glob('*.png'))
            data=bytearray(image.read_bytes());data[16:20]=struct.pack('>I',2868);image.write_bytes(data)
            with self.assertRaises(ValueError):module.prepare(base,'ios')
            self.assertEqual((out/'manifest.json').read_text(),before)
            self.assertFalse((base/'ios/.deliver-staging').exists())


if __name__=='__main__':unittest.main()
