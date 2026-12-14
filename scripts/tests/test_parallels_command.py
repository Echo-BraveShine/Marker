import base64
import importlib.util
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location('parallels_build', Path(__file__).parents[1] / 'parallels/build.py')
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

class ParallelsCommandTests(unittest.TestCase):
    def test_unc_spaces_unicode_and_quotes_survive_transport(self):
        stage = r"\\Mac\Home\中文 user's folder\build"
        flutter = r'C:\Program Files\Flutter\bin\flutter.bat'
        command = module.windows_command(stage, flutter, checks=True)
        self.assertEqual(command[-2], '-EncodedCommand')
        script = base64.b64decode(command[-1]).decode('utf-16-le')
        self.assertIn("$stage = '" + stage.replace("'", "''") + "'", script)
        self.assertIn(flutter, script)
        self.assertIn(' -Checks', script)
        self.assertIn('Test-Path -LiteralPath', script)
        self.assertNotIn(stage, command)
        self.assertIn('UTF8Encoding', script)

    def test_default_build_remains_store(self):
        command = module.windows_command(r'\\Mac\Home\build', 'flutter.bat')
        script = base64.b64decode(command[-1]).decode('utf-16-le')
        self.assertNotIn(' -Portable', script)
        self.assertNotIn(' -Checks', script)

    def test_windows_build_matches_actions_supported_command(self):
        root = Path(__file__).resolve().parents[2]
        worker = (root / 'scripts/parallels/windows.ps1').read_text(encoding='utf-8')
        workflow = (root / '.github/workflows/windows-store.yml').read_text(encoding='utf-8')
        self.assertIn('Invoke-Flutter build windows --release --no-pub', worker)
        self.assertIn('flutter build windows --release --no-pub', workflow)
        self.assertNotIn('--target-platform', worker)
