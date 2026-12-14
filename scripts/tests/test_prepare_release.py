import hashlib
import importlib.util
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location('prepare_release', Path(__file__).resolve().parents[1] / 'quality/prepare_release.py')
release = importlib.util.module_from_spec(spec)
spec.loader.exec_module(release)


class PrepareReleaseTests(unittest.TestCase):
    def test_changed_binary_is_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root/'app.snap').write_bytes(b'original')
            expected = release.digest(root/'app.snap')
            (root/'SHA256SUMS.txt').write_text(f'{expected}  app.snap\n')
            (root/'app.snap').write_bytes(b'changed')
            with self.assertRaisesRegex(ValueError, 'checksum mismatch'):
                release.check_source_checksums(root)

    def test_checksum_sidecar_line_endings_preserve_binary_verification(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root/'app.msix').write_bytes(b'package')
            inner = f'{release.digest(root/"app.msix")}  app.msix\n'
            (root/'app.msix.sha256').write_bytes(inner.encode())
            old = hashlib.sha256(inner.replace('\n', '\r\n').encode()).hexdigest()
            (root/'SHA256SUMS.txt').write_text(f'{release.digest(root/"app.msix")}  app.msix\n{old}  app.msix.sha256\n')
            self.assertEqual(release.check_source_checksums(root), {'app.msix', 'app.msix.sha256'})
            (root/'app.msix').write_bytes(b'corrupt')
            with self.assertRaises(ValueError):
                release.check_source_checksums(root)

    def test_checksum_cannot_escape_artifact_directory(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root/'SHA256SUMS.txt').write_text('0'*64 + '  ../outside\n')
            with self.assertRaisesRegex(ValueError, 'Invalid checksum'):
                release.check_source_checksums(root)


if __name__ == '__main__':
    unittest.main()
