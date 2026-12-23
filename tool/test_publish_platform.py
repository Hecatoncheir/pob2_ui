"""Проверки независимой публикации установщиков на модели ответов GitHub."""
from pathlib import Path
import hashlib
import tempfile
import unittest
from unittest.mock import patch

import publish_platform as platform
from v2_draft import checksums, packages


class PlatformTests(unittest.TestCase):
    def setUp(self):
        self.root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.release = None
        self.actions = []
        self.enterContext(patch.dict(platform.os.environ, GITHUB_REPOSITORY='owner/repo'))
        self.enterContext(patch.object(platform, 'check_remote_tag'))
        self.enterContext(patch.object(platform, 'release_notes', return_value='Описание'))
        self.enterContext(patch.object(platform, 'api', side_effect=self.api))
        self.enterContext(patch.object(platform.subprocess, 'run', side_effect=self.upload))
        self.enterContext(patch.object(platform.subprocess, 'check_output', side_effect=self.contents))

    def api(self, path, *flags, method='GET', body=None):
        if method == 'POST':
            self.assertIsNone(self.release)
            self.assertNotIn("target_commitish", body)
            self.release = dict(id=42, prerelease=False, assets=[], html_url='test', **body)
        if method == 'PATCH':
            self.assertEqual(len(self.release['assets']), 4)
            self.assertEqual(body['make_latest'], 'true')
            self.release.update(body)
        if flags:
            return [[self.release]] if self.release else [[]]
        return {**self.release, 'assets': list(self.release['assets'])}

    def upload(self, cmd, check):
        self.assertNotIn('--clobber', cmd)
        file = cmd[-1]
        self.actions.append(file.name)
        digest = hashlib.sha256(file.read_bytes()).hexdigest()
        self.release['assets'].append(dict(name=file.name, id=len(self.actions), state='uploaded',
                                           digest='sha256:' + digest, size=file.stat().st_size))

    def contents(self, cmd):
        name = self.actions[int(cmd[2].rsplit('/', 1)[1]) - 1]
        return next(self.root.glob('*/' + name)).read_bytes()

    def files(self, target):
        folder = self.root / ('pob2-v2-' + target)
        folder.mkdir(exist_ok=True)
        for name in packages('7.20.0', target):
            (folder / name).write_bytes(name.encode())
            digest = hashlib.sha256(name.encode()).hexdigest()
            (folder / (name + '.sha256')).write_text(f'{digest}  {name}\n')
        return checksums(self.root, '7.20.0', [target])

    def test_platforms_are_additive_and_retries_do_not_replace_assets(self):
        for n, target in enumerate(('windows-x64', 'linux-x64', 'macos-arm64'), 1):
            files = self.files(target)
            platform.publish('v7.20.0', 'sha', files)
            self.assertFalse(self.release['draft'])
            self.assertEqual(self.actions[-1], packages('7.20.0', target)[1])
            platform.publish('v7.20.0', 'sha', files)
            self.assertEqual(len(self.actions), 4*n)
        self.assertEqual(self.release['body'], 'Описание')

    def test_mismatch_and_unexpected_files_stop_uploads(self):
        files = self.files('linux-x64')
        platform.publish('v7.20.0', 'sha', files)
        self.release['assets'][0]['digest'] = 'sha256:bad'
        self.assertRaises(ValueError, platform.publish, 'v7.20.0', 'sha', files)
        self.release['assets'][0]['name'] = 'unexpected'
        self.assertRaises(ValueError, platform.publish, 'v7.20.0', 'sha', self.files('windows-x64'))
        self.assertEqual(len(self.actions), 4)

    def test_only_successful_build_of_requested_platform(self):
        job = dict(name='desktop (ubuntu-22.04, linux-x64, linux) / build', conclusion='success')
        platform.verify_platform([job], 'linux-x64')
        self.assertRaises(ValueError, platform.verify_platform, [job], 'windows-x64')
        for change in (dict(conclusion='cancelled'), dict(name=job['name'].replace('build', 'publish / upload'))):
            self.assertRaises(ValueError, platform.verify_platform, [job | change], 'linux-x64')

    def test_rejects_non_release_inputs(self):
        for tag in ('main', 'v7.20.0-rc.1', 'v7.20.0-dev.1', '../release'):
            self.assertRaises(ValueError, platform.source, tag, 1, 'linux-x64')
        for change in (dict(event='pull_request'), dict(head_branch='other'), dict(path='untrusted.yml')):
            run = dict(event='push', head_branch='main', path='.github/workflows/v2.yml')
            with patch.object(platform, 'api', return_value=run | change):
                self.assertRaises(ValueError, platform.source, 'v7.20.0', 1, 'linux-x64')
