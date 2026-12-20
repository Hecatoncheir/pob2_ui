"""Регрессии правил выпуска и упаковки."""

import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

from release import TARGETS, entry, filename, prepare, stage_engine, version


class ReleaseTests(unittest.TestCase):
    def test_tag_heading(self):
        for heading in ("v7.18.0", "7.18.0", "[7.18.0]", "[v7.18.0] — 2026-12-20"):
            text = f"## [7.18.01]\nДругой номер\n## {heading}\nНовый выпуск\n## [7.17.0]\nАрхив"
            self.assertEqual(entry(text, "7.18.0"), "Новый выпуск\n")

    def test_tag_selects_version_without_changing_pubspec(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            (root / 'pubspec.yaml').write_text('version: 1.0.17+66\n')
            with patch.dict(os.environ, POB2_RELEASE_TAG=''):
                self.assertEqual(version(root), '1.0.17')
            with patch.dict(os.environ, POB2_RELEASE_TAG='v1.20.30'):
                self.assertEqual(version(root), '1.20.30')
                self.assertEqual(version(root, tag='v1.2.3'), '1.2.3')

    def test_refuses_invalid_tags(self):
        for invalid in ['', 'main', 'v01.2.3', 'v1.02.3', 'v1.2.03', 'v9.9.9', 'v1.2.3-beta']:
            with self.subTest(tag=invalid), self.assertRaises(ValueError):
                version(tag=invalid)
        with patch.dict(os.environ, POB2_RELEASE_TAG='main'), self.assertRaises(ValueError):
            version()

    def test_changelog_contains_only_requested_section(self):
        text = '## [Не выпущено]\n- Потом\n\n## [1.2.3] - 2026-11-05\n- Нужно\n\n## [1.2.2] - 2026-10-05\n- Раньше\n'
        self.assertEqual(entry(text, '1.2.3'), '- Нужно\n')
        self.assertEqual(entry(text.replace('\n', '\r\n'), '1.2.3'), '- Нужно\n')
        self.assertEqual(entry(text.replace(' - 2026-11-05', ''), '1.2.3'), '- Нужно\n')
        self.assertEqual(entry(text, '1.2.30'), '')
        self.assertEqual(entry(text.replace('- Нужно', ''), '1.2.3'), '')

    @patch('release.subprocess.run', return_value=subprocess.CompletedProcess([], 0))
    @patch('release.subprocess.check_output', return_value=b'{"version":"v0.0.13-rc.2"}')
    def test_stages_engine_by_native_executable(self, command, probe):
        folders = {
            'windows-x64': ('build/windows/x64/runner/Release', 'pob2-engine.exe'),
            'linux-x64': ('build/linux/x64/release/bundle', 'pob2-engine'),
            'macos-arm64': ('build/macos/Build/Products/Release/PoB II.app/Contents/MacOS', 'pob2-engine'),
        }
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            binary = root / 'verified'
            binary.write_bytes(b'engine')
            (root / 'tool').mkdir()
            (root / 'tool/engine-release.txt').write_text('v0.0.13-rc.2\n')
            for target, (folder, name) in folders.items():
                with self.subTest(target=target):
                    (root / folder).mkdir(parents=True)
                    directory = root / folder
                    manifest_dir = directory.parent / 'Resources' if target == 'macos-arm64' else directory
                    manifest_dir.mkdir(exist_ok=True)
                    stage_engine(target, binary, 'v0.0.13-rc.2', root=root)
                    self.assertEqual((directory / name).read_bytes(), b'engine')
                    mcp = directory / ('pob2mcp.exe' if target == 'windows-x64' else 'pob2mcp')
                    self.assertEqual(mcp.read_bytes(), b'engine')
                    self.assertEqual((manifest_dir / 'pob2-engine.version').read_text().strip(), 'v0.0.13-rc.2')
                    stage_engine(target, root=root)
                    self.assertEqual(command.call_args.args[0], [directory / name, '--version'])
                    self.assertEqual(Path(probe.call_args.args[0][0]).name, mcp.name)

    def test_does_not_stage_mcp_for_older_engine(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            directory = root / 'build/linux/x64/release/bundle'
            directory.mkdir(parents=True)
            binary = root / 'verified'
            binary.write_bytes(b'engine')
            mcp = directory / 'pob2mcp'
            mcp.write_bytes(b'previous mcp')
            with patch('release.subprocess.check_output', return_value=b'{"version":"v0.0.22"}'), \
                    patch('release.subprocess.run', return_value=subprocess.CompletedProcess([], 2)):
                stage_engine('linux-x64', binary, 'v0.0.22', root=root)
            self.assertFalse(mcp.exists())

    def test_refuses_missing_or_mismatched_engine(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            directory = root / 'build/linux/x64/release/bundle'
            directory.mkdir(parents=True)
            tag = 'v0.0.20'
            with self.assertRaisesRegex(ValueError, 'нет комплектного движка'):
                stage_engine('linux-x64', tag=tag, root=root)
            engine = directory / 'pob2-engine'
            manifest = directory / 'pob2-engine.version'
            engine.write_bytes(b'previous')
            manifest.write_text('v0.0.19\n')
            with self.assertRaisesRegex(ValueError, 'pob2-engine.version'):
                stage_engine('linux-x64', tag=tag, root=root)
            candidate = root / 'candidate'
            candidate.write_bytes(b'candidate')
            with patch('release.subprocess.check_output', return_value=b'{"version":"dev"}'):
                with self.assertRaisesRegex(ValueError, 'не подтвердил версию'):
                    stage_engine('linux-x64', candidate, tag, root=root)
            self.assertEqual(engine.read_bytes(), b'previous')
            self.assertEqual(manifest.read_text(), 'v0.0.19\n')

    def test_all_three_installers_are_required(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            directory = root / 'packages'
            directory.mkdir()
            with self.assertRaises(ValueError):
                prepare('v1.2.3', directory, root=root)
            for target in TARGETS:
                (directory / filename('1.2.3', target)).write_bytes(target.encode())
            (directory / 'private.txt').write_text('secret')
            prepare('v1.2.3', directory, root=root)
            notes = directory / 'RELEASE_NOTES.md'
            self.assertEqual(notes.read_bytes(), b'')
            (root / 'CHANGELOG.md').write_text('## [1.2.3]\n\nОписание\n', encoding='utf-8')
            prepare('v1.2.3', directory, root=root)
            lines = (directory / 'SHA256SUMS').read_text().splitlines()
            self.assertEqual(len(lines), 3)
            self.assertNotIn('private', '\n'.join(lines))
            self.assertEqual(notes.read_text(encoding='utf-8'), 'Описание\n')


if __name__ == '__main__':
    unittest.main()
