"""Проверка очистки временного каталога после закрытия приложения."""
import unittest
from unittest.mock import Mock, patch

from check_profile import remove_native_profile


def windows_error(code):
    error = PermissionError()
    error.winerror = code
    return error


class CleanupTest(unittest.TestCase):
    def test_waits_until_windows_releases_files(self):
        for code in (5, 32, 33):
            with self.subTest(code=code), patch("check_profile.time.sleep") as sleep:
                folder = Mock()
                folder.cleanup.side_effect = [windows_error(code), None]
                remove_native_profile(folder)
                self.assertEqual(folder.cleanup.call_count, 2)
                sleep.assert_called_once()

    def test_unrelated_errors_are_propagated(self):
        folder = Mock()
        folder.cleanup.side_effect = PermissionError()
        self.assertRaises(PermissionError, remove_native_profile, folder)
        folder.cleanup.assert_called_once()

    def test_permanent_lock_fails_on_timeout(self):
        folder = Mock()
        folder.cleanup.side_effect = windows_error(5)
        with patch("check_profile.time.monotonic", side_effect=[0, 0, 31]), patch("check_profile.time.sleep"):
            self.assertRaisesRegex(RuntimeError, "заблокированы", remove_native_profile, folder)
