"""Проверки публикации без записи на GitHub."""

from copy import deepcopy
import hashlib
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import publish_release as release
from release import TARGETS, filename, prepare

TAG = 'v1.4.0'
SHA = 'a' * 40
SOURCE = ('Исходный Path of Building PoE2 — '
          '[v0.24.7](https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/releases/tag/v0.24.7).\n\n')


class PublishTests(unittest.TestCase):
    def setUp(self):
        self.root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        components = self.root / 'lib/data/engine_components.dart'
        components.parent.mkdir(parents=True)
        components.write_text("const _defaultPobTag = 'v0.24.7';\n", encoding='utf-8')
        self.enterContext(patch('publish_release.ROOT', self.root))
        self.names = [filename(TAG[1:], target) for target in TARGETS]
        for name in self.names:
            (self.root / name).write_bytes(name.encode())
        prepare(TAG, self.root, root=self.root)
        (self.root / 'RELEASE_NOTES.md').write_bytes('Точные заметки\n'.encode())
        self.manifest = (self.root / release.MANIFEST).read_bytes()
        files = [self.root / name for name in [*self.names, release.MANIFEST]]
        self.assets = [
            {'name': f.name, 'digest': 'sha256:' + hashlib.sha256(f.read_bytes()).hexdigest(),
             'state': 'uploaded', 'size': f.stat().st_size, 'id': i}
            for i, f in enumerate(files)
        ]
        self.draft = {'id': 42, 'tag_name': TAG, 'draft': True, 'prerelease': False, 'assets': []}
        self.ready = {**self.draft, 'assets': self.assets}
        self.public = {**self.ready, 'draft': False}
        self.api = self.enterContext(patch('publish_release.api'))
        self.upload = self.enterContext(patch('publish_release.subprocess.run'))
        self.check_output = self.enterContext(patch('publish_release.subprocess.check_output', side_effect=self.output))
        self.ancestors = ''
        self.remote = f'{SHA}\trefs/tags/{TAG}\n'

    def output(self, command, **kwargs):
        if command[:3] == ['git', 'rev-parse', 'HEAD']:
            return SHA + '\n'
        if command[:2] == ['git', 'ls-remote']:
            return self.remote
        if command[:3] == ['git', 'tag', '--merged']:
            return self.ancestors
        if command == ['gh', 'api', release.RELEASES + '/assets/3', '-H', 'Accept: application/octet-stream']:
            return self.manifest
        self.fail(f'Непредусмотренная команда {command}')

    def publish(self):
        release.publish(TAG, SHA, self.root)

    def test_creates_draft_then_publishes_all_four_verified_files(self):
        ref = 'refs/tags/' + TAG
        self.remote = f'{"b" * 40}\t{ref}\n{SHA}\t{ref}^{{}}\n'
        self.api.side_effect = [[[]], self.draft, self.draft, self.ready, self.public, self.public]
        self.publish()
        create = self.api.call_args_list[1].kwargs['body']
        self.assertTrue(create['draft'])
        self.assertEqual(create['body'], SOURCE + 'Точные заметки\n')
        publish = self.api.call_args_list[-2].kwargs
        self.assertFalse(publish['body']['draft'])
        self.assertEqual(publish['method'], 'PATCH')
        uploaded = self.upload.call_args.args[0]
        self.assertEqual([p.name for p in uploaded if isinstance(p, Path)], [*self.names, release.MANIFEST])

    def test_resumes_partial_draft_and_generates_notes_from_published_ancestor(self):
        (self.root / 'RELEASE_NOTES.md').write_bytes(b'')
        partial = {**self.draft, 'assets': [self.assets[0], {**self.assets[1], 'digest': 'sha256:старый'}]}
        older = ['components-9', 'v1.3.9', 'v1.3.8', 'v1.3.7', 'v1.3.6', 'v1.9.9']
        self.ancestors = '\n'.join(tag for tag in older if tag != 'v1.3.7')
        history = [{**self.public, 'tag_name': tag, 'draft': tag == 'v1.3.8', 'prerelease': tag == 'v1.3.9'}
                   for tag in older]
        self.api.side_effect = [[[partial], history], {'body': 'Автоматические заметки'}, partial,
                                self.ready, self.public, self.public]
        self.publish()
        notes = self.api.call_args_list[1]
        self.assertTrue(notes.args[0].endswith('/generate-notes'))
        self.assertEqual(notes.kwargs['body']['previous_tag_name'], 'v1.3.6')
        self.assertEqual(self.api.call_args_list[-2].kwargs['body']['body'], SOURCE + 'Автоматические заметки')
        uploaded = self.upload.call_args.args[0]
        self.assertEqual([p.name for p in uploaded if isinstance(p, Path)], [*self.names[1:], release.MANIFEST])

    def test_existing_public_release_uses_its_own_manifest(self):
        (self.root / self.names[0]).write_bytes(b'new build')
        prepare(TAG, self.root, root=self.root)
        self.api.return_value = [[self.public]]
        self.publish()
        self.api.assert_called_once()
        self.upload.assert_not_called()
        self.manifest = self.manifest.replace(self.assets[0]['digest'][7:].encode(), b'0' * 64)
        with self.assertRaisesRegex(ValueError, 'Контрольные суммы GitHub'):
            self.publish()
        self.upload.assert_not_called()

    def test_rejects_moved_tag_and_corrupt_local_installer(self):
        self.remote = self.remote.replace(SHA, 'b' * 40)
        with self.assertRaisesRegex(ValueError, 'другой коммит'):
            self.publish()
        self.remote = self.remote.replace('b' * 40, SHA)
        (self.root / self.names[0]).write_bytes(b'corrupt')
        with self.assertRaisesRegex(ValueError, 'Локальный установщик'):
            self.publish()
        self.api.assert_not_called()
        self.upload.assert_not_called()

    def test_updated_tag_stops_ready_draft_before_publication(self):
        self.api.side_effect = [[[self.ready]], self.ready, self.ready]
        with patch('publish_release.check_remote_tag', side_effect=[None, ValueError('Тег перемещён')]):
            with self.assertRaisesRegex(ValueError, 'Тег перемещён'):
                self.publish()
        self.assertTrue(all(c.kwargs.get('method', 'GET') == 'GET' for c in self.api.call_args_list))
        self.upload.assert_not_called()

    def test_detects_asset_change_after_publishing(self):
        altered = deepcopy(self.public)
        altered['assets'][1]['digest'] = 'sha256:' + 'c' * 64
        self.api.side_effect = [[[self.ready]], self.ready, self.ready, self.public, altered]
        with self.assertRaisesRegex(ValueError, 'После публикации'):
            self.publish()


if __name__ == '__main__':
    unittest.main()
