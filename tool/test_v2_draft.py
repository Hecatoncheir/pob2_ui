"""Проверка соответствия тега и типа выпуска без запросов к GitHub."""
import unittest
from unittest.mock import patch

import v2_draft


class DraftTest(unittest.TestCase):
    def test_release_kind(self):
        for tag in ("v2.0.0", "v2.0.0-rc.2", "v3.0.0", "v3.0.0-rc.1"):
            for preliminary in (True, False):
                for unpublished in (True, False):
                    with self.subTest(tag=tag, preliminary=preliminary, draft=unpublished):
                        info = dict(tag_name=tag, draft=unpublished, prerelease=preliminary, assets=[])
                        with patch.object(v2_draft, "api", return_value=info):
                            if unpublished and preliminary == ("-rc." in tag):
                                self.assertEqual(v2_draft.draft(tag, 1), {})
                            else:
                                self.assertRaises(ValueError, v2_draft.draft, tag, 1)

    def test_unrelated_tag(self):
        info = dict(tag_name="v2.0.1", draft=True, prerelease=False, assets=[])
        with patch.object(v2_draft, "api", return_value=info):
            self.assertRaises(ValueError, v2_draft.draft, "v2.0.0", 1)

    def test_invalid_tags(self):
        for tag in ("v1.0.0", "v4.0.0", "v3.00.0", "v2.01.0", "v2.0.0-rc.0", "v2.0.0-dev.1", "v2.0.0/"):
            with self.subTest(tag=tag), patch.object(v2_draft, "api") as api:
                self.assertRaises(ValueError, v2_draft.stage, tag, 1, 2)
                api.assert_not_called()
