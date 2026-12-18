"""Номер исправления интерфейса не меняет версию движка и MCP."""
import unittest

from v2_bundle import engine_version
from v2_installer import missing_update
from v2_version import tagged_pubspec


class BundleTest(unittest.TestCase):
    def test_missing_update_is_newer(self):
        self.assertEqual(missing_update("6.0.0"), "6.0.1")
        self.assertEqual(missing_update("6.0.1"), "6.0.2")
        self.assertEqual(missing_update("6.0.9-rc.3"), "6.0.10")

    def test_pinned_engine(self):
        self.assertEqual(engine_version("6.0.1", "v6.0.0"), "6.0.0")
        self.assertEqual(engine_version("6.0.1", "v6.0.1"), "6.0.1")
        self.assertEqual(engine_version("6.0.0-rc.2", "v6.0.0-rc.2"), "6.0.0-rc.2")
        self.assertEqual(engine_version("8.0.0", "v7.14.1"), "7.14.1")

    def test_incompatible_pin(self):
        for tag in ("v6.1.0", "v6.0.2", "v6.0.00", "6.0.0", "v6.0.0-rc.1"):
            with self.subTest(tag=tag):
                self.assertRaises(ValueError, engine_version, "6.0.1", tag)
        self.assertRaises(ValueError, engine_version, "6.0.1-rc.2", "v6.0.0")
        self.assertRaises(ValueError, engine_version, "6.0.1-rc.2", "v6.0.1-rc.1")

    def test_tag_sets_version_without_requiring_pubspec_bump(self):
        source = "name: pob2_ui\nversion: 7.14.1+420\n"
        self.assertEqual(tagged_pubspec(source, "v8.0.0"), "name: pob2_ui\nversion: 8.0.0+420\n")
        self.assertRaises(ValueError, tagged_pubspec, source, "v8.00.0")
