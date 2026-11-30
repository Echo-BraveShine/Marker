import importlib.util
from pathlib import Path
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('prepare_snap', ROOT / 'scripts/prepare_snap.py')
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class SnapPackageTests(unittest.TestCase):
    def test_version_and_complete_bundle_are_staged_without_stale_files(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / 'pubspec.yaml').write_text('# 中文\nversion: 1.2.3+7\n', encoding='utf-8')
            (root / 'snap').mkdir()
            (root / 'snap/snapcraft.yaml').write_text("name: marker-document\nversion: '0'\n")
            bundle = root / 'build/linux/arm64/release/bundle'
            for relative in ['marker', 'lib/libapp.so', 'data/icudtl.dat',
                             'data/flutter_assets/assets/fonts/NotoSansSC.ttf']:
                target = bundle / relative
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(b'fixture')
            self.assertEqual(module.prepare(root, 'arm64'), '1.2.3+7')
            staged = root / 'snap/local/bundle'
            self.assertTrue((staged / 'lib/libapp.so').is_file())
            (staged / 'stale').touch()
            module.prepare(root, 'arm64')
            self.assertFalse((staged / 'stale').exists())
            self.assertIn("version: '1.2.3+7'", (root / 'snap/snapcraft.yaml').read_text())

    def test_incomplete_build_cannot_be_packaged(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / 'pubspec.yaml').write_text('version: 1.0.0+1\n')
            with self.assertRaisesRegex(ValueError, 'Missing release file'):
                module.prepare(root, 'x64')
