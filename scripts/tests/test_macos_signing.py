import importlib.util
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location(
    'macos_signing', ROOT / 'scripts/ci/sign-macos-bundle.py')
signing = importlib.util.module_from_spec(spec)
spec.loader.exec_module(signing)


class MacosSigningTests(unittest.TestCase):
    def test_code_precedes_nested_bundles_and_symlinks_are_skipped(self):
        with tempfile.TemporaryDirectory() as folder:
            app = Path(folder) / 'Marker.app'
            framework = app / 'Contents/Frameworks/Test.framework'
            framework.mkdir(parents=True)
            binary = framework / 'Test'
            binary.write_bytes(bytes.fromhex('cffaedfe'))
            (framework / 'Alias').symlink_to('Test')
            (framework / 'asset').write_text('resource', encoding='utf-8')
            self.assertEqual(signing.signing_order(app), [binary, framework, app])

    @unittest.skipUnless(sys.platform == 'darwin' and shutil.which('clang'),
                         'Requires macOS codesign and clang')
    def test_modified_nested_code_can_be_resealed_and_verified(self):
        with tempfile.TemporaryDirectory(prefix='marker-sign-中文 ') as folder:
            app = Path(folder) / 'Marker.app'
            executable = app / 'Contents/MacOS/Marker'
            library = app / 'Contents/Frameworks/libTest.dylib'
            executable.parent.mkdir(parents=True)
            library.parent.mkdir(parents=True)
            source = Path(folder) / 'main.c'
            source.write_text('int main(void) { return 0; }\n', encoding='utf-8')
            subprocess.run(['clang', str(source), '-o', str(executable)], check=True)
            subprocess.run(['clang', '-dynamiclib', str(source), '-o', str(library)], check=True)
            with (app / 'Contents/Info.plist').open('wb') as stream:
                plistlib.dump({'CFBundleExecutable': 'Marker',
                               'CFBundleIdentifier': 'dev.ekko.signingtest',
                               'CFBundlePackageType': 'APPL'}, stream)
            signing.sign(app)
            # Rebuilding nested code invalidates the outer bundle seal.
            source.write_text('int main(void) { return 1; }\n', encoding='utf-8')
            subprocess.run(['clang', '-dynamiclib', str(source), '-o', str(library)], check=True)
            invalid = subprocess.run(['codesign', '--verify', '--deep', '--strict', str(app)],
                                     capture_output=True)
            self.assertNotEqual(invalid.returncode, 0)
            signing.sign(app)
