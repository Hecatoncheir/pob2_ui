"""Проверка соответствия тега и типа выпуска без запросов к GitHub."""
import unittest
from unittest.mock import patch

import v2_draft


class DraftTest(unittest.TestCase):
    def test_installer_recheck_matches_parent_and_only_test_files(self):
        run = dict(head_branch="main", head_sha="9fcf587f888a2a6c0bf64ee79271e46854d1e7e2",
                   event="push", path=".github/workflows/v2.yml", conclusion="success")
        files = [dict(filename=name, status="modified")
                 for name in ("tool/accept_upgrade.py", "tool/v2_installer.py")]
        diff = dict(files=files, parents=[dict(sha="tag")])
        with patch.object(v2_draft, "api", side_effect=[run, diff, dict(sha="tag")]):
            v2_draft.verify_run("v6.0.0", 1)
        with patch.object(v2_draft, "api", side_effect=[run, diff, dict(sha="other")]):
            self.assertRaises(ValueError, v2_draft.verify_run, "v6.0.0", 1)
        with patch.object(v2_draft, "api", side_effect=[dict(run, head_sha="other"), dict(sha="tag")]):
            self.assertRaises(ValueError, v2_draft.verify_run, "v6.0.0", 1)
        files.append(dict(filename="lib/main.dart", status="modified"))
        with patch.object(v2_draft, "api", side_effect=[run, diff]):
            self.assertRaises(ValueError, v2_draft.verify_run, "v6.0.0", 1)

    def test_release_kind(self):
        for tag in ("v2.0.0", "v2.0.0-rc.2", "v3.0.0", "v3.0.0-rc.1", "v4.0.0", "v5.0.0", "v5.0.0-rc.1", "v6.0.0", "v6.0.0-rc.1", "v7.0.0", "v7.0.0-rc.1"):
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
        for tag in ("v1.0.0", "v8.0.0", "v3.00.0", "v2.01.0", "v2.0.0-rc.0", "v2.0.0-dev.1", "v2.0.0/"):
            with self.subTest(tag=tag), patch.object(v2_draft, "api") as api:
                self.assertRaises(ValueError, v2_draft.stage, tag, 1, 2)
                api.assert_not_called()

    def test_macos_recovery_needs_same_verified_tag(self):
        jobs = [
            dict(name="desktop (ubuntu, linux, linux-x64, bin)", conclusion="success"),
            dict(name="desktop (windows, windows, windows-x64, bin)", conclusion="success"),
            dict(name="desktop (macos, macos, macos-arm64, bin)", status="queued", steps=[], conclusion=None),
        ]
        other = dict(path=".github/workflows/macos-rebuild.yml", event="workflow_dispatch", head_branch="main",
                     display_title="macOS 26 · v3.1.0 · abc", conclusion="success")

        def verify(tasks, build):
            with patch.object(v2_draft, "api", side_effect=[dict(jobs=tasks), build]):
                v2_draft.verify_rebuild("v3.1.0", 1, "abc", 2)

        verify(jobs, other)
        for key in other:
            self.assertRaises(ValueError, verify, jobs, {**other, key: "unknown"})
        for index in (0, 1):
            self.assertRaises(ValueError, verify, jobs[:index]+jobs[index+1:], other)
        self.assertRaises(ValueError, verify, jobs[:2]+[dict(jobs[2], steps=[{"conclusion":"failure"}])], other)
        self.assertRaises(ValueError, verify, jobs[:2]+[dict(jobs[2], status="completed", conclusion="failure")], other)
