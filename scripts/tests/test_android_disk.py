"""Exercise hosted-runner guards and capacity errors without deleting anything."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'ci/prepare-android-disk.sh'


class AndroidDiskTests(unittest.TestCase):
    def probe(self, free_kb, runner='github-hosted'):
        with tempfile.TemporaryDirectory() as temporary:
            binary = Path(temporary)
            for name, content in {
                'sudo': '#!/bin/sh\n# Mock: never run the requested cleanup.\nexit 0\n',
                'df': f'#!/bin/sh\necho "Filesystem 1024-blocks Used Available Capacity Mounted"\necho "mock 99999999 1 {free_kb} 1% /"\n',
            }.items():
                path = binary/name
                path.write_text(content)
                path.chmod(0o755)
            env = dict(os.environ, GITHUB_ACTIONS='true', RUNNER_ENVIRONMENT=runner,
                       RUNNER_OS='Linux', PATH=f'{binary}:/usr/bin:/bin')
            return subprocess.run(['bash', str(SCRIPT)], env=env, text=True, capture_output=True)

    def test_self_hosted_is_never_cleaned(self):
        result = self.probe(0, runner='self-hosted')
        self.assertEqual(result.returncode, 0)
        self.assertIn('Skipping', result.stdout)
        self.assertNotIn('Filesystem', result.stdout)

    def test_low_space_fails_before_ndk_install(self):
        result = self.probe(1024)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('at least 12 GiB', result.stdout)

    def test_sufficient_space_proceeds(self):
        result = self.probe(24 * 1024 * 1024)
        self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == '__main__':
    unittest.main()
