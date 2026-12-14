import importlib.util
import os
from pathlib import Path
import sys
import tempfile
import unittest

SOURCE = Path(__file__).resolve().parents[1] / 'quality/release_check.py'
spec = importlib.util.spec_from_file_location('release_quality', SOURCE)
quality = importlib.util.module_from_spec(spec)
spec.loader.exec_module(quality)


class ReleaseQualityTests(unittest.TestCase):
    def test_failed_command_keeps_output_and_failure_status(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            result = quality.run_step('failure', [sys.executable, '-c',
                'print("disk conflict preserved"); raise SystemExit(7)'], folder, 10, os.environ.copy())
            self.assertEqual(result['status'], 'failed')
            self.assertEqual(result['exit_code'], 7)
            self.assertIn('disk conflict preserved', (folder / result['log']).read_text())

    def test_timeout_is_reported_as_failure_instead_of_success(self):
        with tempfile.TemporaryDirectory() as tmp:
            result = quality.run_step('timeout', [sys.executable, '-c',
                'import time; time.sleep(30)'], Path(tmp), 0.1, os.environ.copy())
            self.assertEqual(result['status'], 'timed_out')

    def test_report_retains_samples_and_device_validation_boundary(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            result = quality.run_step('benchmark', [sys.executable, '-c',
                'print("PERF input_us=123"); print("PERF preview_us=456")'], folder, 10, os.environ.copy())
            quality.write_report(folder, dict(host='test', started_utc='test',
                status='passed (device acceptance pending)', steps=[result]))
            text = (folder / 'report.md').read_text()
            self.assertIn('PERF input_us=123', text)
            self.assertIn('PERF preview_us=456', text)
            for platform in quality.MANUAL:
                self.assertIn(f'{platform} — pending', text)


if __name__ == '__main__':
    unittest.main()
