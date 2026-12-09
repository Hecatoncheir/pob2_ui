"""Проверить настоящий код завершения готового PoB II после команды MCP."""

import argparse
import hashlib
from contextlib import ExitStack
import json
import os
from pathlib import Path
import queue
import subprocess
import threading
import time
from urllib.request import Request, urlopen

from check_profile import stop_profile_engine, temporary_profile, wait_for

ROOT = Path(__file__).resolve().parents[1]
BINARIES = {
    'windows-x64': 'build/windows/x64/runner/Release/pob2_ui.exe',
    'linux-x64': 'build/linux/x64/release/bundle/pob2_ui',
    'macos-arm64': 'build/macos/Build/Products/Release/PoB II.app/Contents/MacOS/PoB II',
}


def failure_status(profile):
    try:
        endpoint = json.loads((profile / 'mcp-editor/endpoint.json').read_text())
        payload = json.dumps({'tool': 'pob_editor_status', 'arguments': {},
                              'revision': None}).encode()
        request = Request(f"http://127.0.0.1:{endpoint['port']}/edit", data=payload,
                          headers={'Authorization': 'Bearer ' + endpoint['token'],
                                   'Content-Type': 'application/json'})
        with urlopen(request, timeout=5) as response:
            status = json.load(response)['result']
        return {key: status.get(key) for key in
                ('busy', 'dialogOpen', 'status', 'error', 'log')}
    except (OSError, ValueError, KeyError) as error:
        return {'diagnosticError': str(error)}


class Editor:
    def __init__(self, profile, engine, environment):
        endpoint = str(profile / 'mcp-editor/endpoint.json')
        command = [engine, 'editor', '--endpoint', endpoint]
        self.process = subprocess.Popen(
            command, env=environment, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            text=True, encoding='utf-8',
        )
        self.lines = queue.Queue()
        self.counter = 0
        threading.Thread(target=self._read, daemon=True).start()
        threading.Thread(target=lambda: self.process.stderr.read(), daemon=True).start()
        self.rpc('initialize', {'protocolVersion': '2025-11-25', 'capabilities': {},
                                'clientInfo': {'name': 'release-lifecycle-check', 'version': '1'}})
        self.process.stdin.write(json.dumps({'jsonrpc': '2.0', 'method': 'notifications/initialized'}) + '\n')
        self.process.stdin.flush()

    def _read(self):
        for line in self.process.stdout:
            self.lines.put(line)

    def rpc(self, method, params):
        self.counter += 1
        self.process.stdin.write(json.dumps({
            'jsonrpc': '2.0', 'id': self.counter, 'method': method, 'params': params,
        }) + '\n')
        self.process.stdin.flush()
        response = json.loads(self.lines.get(timeout=240))
        if 'error' in response:
            raise RuntimeError(response['error'])
        return response['result']

    def call(self, name, arguments=None):
        response = self.rpc('tools/call', {'name': name, 'arguments': arguments or {}})
        if response.get('isError'):
            raise RuntimeError(response)
        return response['structuredContent']['result']

    def close(self):
        self.process.stdin.close()
        try:
            self.process.wait(timeout=10)
        except subprocess.TimeoutExpired:
            self.process.kill()
            self.process.wait()


def wait_for_editor(process, profile):
    for _ in range(600):
        if process.poll() is not None:
            raise RuntimeError(f'Приложение завершилось до включения MCP: {process.returncode}')
        if (profile / 'mcp-editor/endpoint.json').is_file():
            return
        time.sleep(.2)
    raise TimeoutError('Приложение не включило MCP')


def check(binary, engine):
    with temporary_profile('pob2-mcp-exit-') as profile, ExitStack() as cleanup:
        builds = profile / 'builds'
        builds.mkdir()
        environment = dict(os.environ, POB2_UI_HOME=str(profile))
        prepare_runtime(profile, engine, environment)
        cleanup.callback(stop_profile_engine, binary, profile, environment, Path(engine))
        (profile / 'pob-builds.json').write_text(json.dumps({
            'directory': str(builds), 'migrated': True,
        }), encoding='utf-8')
        process = subprocess.Popen([str(binary), '--mcp-editor'], env=environment)
        editor = None
        try:
            wait_for_editor(process, profile)
            editor = Editor(profile, engine, environment)
            tools = editor.rpc('tools/list', {})['tools']
            assert any(tool['name'] == 'pob_compare_supports' for tool in tools), tools
            status = editor.call('pob_editor_status')
            assert not status['dialogOpen'], status
            assert status['processId'] == process.pid, status
            classes = editor.call('pob_catalog', {'kind': 'classes'})['entries']
            witch = next(entry for entry in classes if entry['name'] == 'Witch')
            editor.call('pob_create_build', {'classId': witch['id'], 'level': 90,
                                            'name': 'MCP lifecycle check'})
            editor.call('pob_editor_status')
            socket_limits = supports_socket_limits(engine)
            check_support_comparison(editor, socket_limits)
            if socket_limits:
                check_imported_socket_capacity(editor)
            check_visible_edit(editor)
            assert_window_image(editor)
            assert not (profile / 'components.json').exists()
            editor_call_when_idle(editor, 'pob_editor_app', {'action': 'save'}, timeout=120)
            editor_call_when_idle(editor, 'pob_editor_app', {'action': 'close'})
            code = process.wait(timeout=30)
            assert code == 0, f'После ответа MCP процесс завершился с кодом {code}'
            assert list(builds.glob('*.xml')), 'Не сохранён XML'
            return {'appVersion': status['appVersion'], 'appBuild': status['appBuild'],
                    'tools': len(tools), 'exitCode': code, 'xmlSaved': True, 'nativeEditor': True}
        except Exception:
            print(json.dumps({'failureStatus': failure_status(profile)},
                             ensure_ascii=False), flush=True)
            raise
        finally:
            if process.poll() is None:
                process.terminate()
                process.wait(timeout=15)
            if editor is not None:
                editor.close()


def check_visible_edit(editor):
    def ui(**args):
        return editor.call('pob_editor_ui', args)

    assert ui(action='navigate', page='library')['page'] == 'library'
    editor_call_when_idle(editor, 'pob_set_custom_mods', {'text': '+10 to maximum Life'})

    def showing_edit():
        status = ui(action='status')
        return (status['page'], status['tab']) == ('workspace', 'conditions')

    wait_for(showing_edit, 'Окно не показало изменённые условия сборки', timeout=10)
    assert '+10 to maximum Life' in editor.call('pob_export_xml')['xml']


def supports_socket_limits(engine):
    info = subprocess.check_output([engine, '--version', '--json'], timeout=20)
    version = json.loads(info)['version']
    if version == 'dev':
        return True
    release = version.removeprefix('v').partition('-')[0]
    return tuple(map(int, release.split('.'))) >= (0, 0, 22)


def check_support_comparison(editor, socket_limits):
    status = editor.call('pob_editor_status')
    xml = editor.call('pob_export_xml')['xml']
    checked = editor.call('pob_check_build')
    revision = checked['revision']
    skill = 'Metadata/Items/Gems/SkillGemFireball'
    support = 'Metadata/Items/Gems/SkillGemControlledDestructionSupport'
    draft = {'targetIndex': 1, 'gems': [{'id': skill, 'level': 8}]}
    composition = editor.call('pob_gem_supports', draft)
    expected_sockets = {
        'scope': 'group', 'supportsAllowed': True, 'supportCount': 0,
        'enabledSupportCount': 0, 'capacity': None, 'capacityStatus': 'unavailable',
    }
    if socket_limits:
        assert checked['report']['maxSupportGems'] == 5
        expected_sockets['maxSupportGems'] = 5
    assert composition['sockets'] == expected_sockets, composition
    args = dict(draft, supportIds=['unknown', support], expectedRevision=revision)
    preview = editor.call('pob_compare_supports', args)
    assert preview['xmlHash'] == hashlib.sha256(xml.encode('utf-8')).hexdigest(), preview
    assert preview['baseRevision'] == revision, preview
    error, result = preview['entries']
    assert error['supportId'] == 'unknown' and error['error']['code'] == 'UNKNOWN_SUPPORT_ID', error
    assert result['supportId'] == support and result['source'] == 'original-lua', result
    assert result['after'] > result['before'] and abs(result['delta'] - (result['after'] - result['before'])) < 1e-8, result
    stale = editor.rpc('tools/call', {'name': 'pob_compare_supports', 'arguments': dict(args, expectedRevision=revision + 1)})
    assert stale.get('isError') and 'STALE_REVISION' in str(stale['content']), stale
    assert editor.call('pob_export_xml')['xml'] == xml
    assert editor.call('pob_check_build')['revision'] == revision
    assert editor.call('pob_editor_status')['history'] == status['history']


def check_imported_socket_capacity(editor):
    character = {'name': 'Witch', 'class': 'Witch', 'level': 42, 'passives': {'hashes': [54447]},
                 'skills': [{'typeLine': 'Fireball', 'properties': [], 'gemSockets': ['W', 'W', 'W']}]}
    editor.call('pob_import_character', {'character': character})
    report = editor.call('pob_check_build')['report']
    group = next(group for group in report['groups'] if group['gems'])
    fireball = group['gems'][0]
    assert fireball['supportSocketCount'] == 3, fireball
    selection = {'groupId': group['id'], 'targetIndex': 1,
                 'gems': [{'id': fireball['id'], 'sourceIndex': 1}]}
    sockets = editor.call('pob_gem_supports', selection)['sockets']
    assert (sockets['maxSupportGems'], sockets['capacity'], sockets['capacityStatus']) == (5, 3, 'known'), sockets


def prepare_runtime(profile, engine, environment):
    environment['POB2_ENGINE_EXECUTABLE'] = engine
    environment['POB2_UI_PYTHON'] = str(profile / 'python-not-installed')
    subprocess.run([engine, 'pob-data', 'ensure'], env=environment, check=True, timeout=310)


def editor_call_when_idle(editor, name, arguments, timeout=30):
    def apply():
        status = editor.call('pob_editor_status')
        if status['busy'] or status['dialogOpen']:
            return False
        if status['error']:
            raise RuntimeError(status['error'])
        try:
            editor.call(name, arguments)
        except RuntimeError as error:
            result = error.args[0]
            if isinstance(result, dict) and any('"APP_BUSY"' in item.get('text', '')
                                                for item in result.get('content', [])):
                return False
            raise
        return True
    wait_for(apply, f'Редактор PoB II остался занят перед командой {name}', timeout=timeout)


def assert_window_image(editor):
    result = editor.rpc('tools/call', {
        'name': 'pob_editor_ui', 'arguments': {'action': 'screenshot'},
    })
    assert not result.get('isError'), result
    assert any(item.get('mimeType') == 'image/png' and item.get('data', '').startswith('iVBORw0KGgo')
               for item in result['content']), 'Go MCP не вернул PNG окна'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--target', required=True, choices=BINARIES)
    parser.add_argument('--engine', default=os.environ.get('POB2_PACKAGED_ENGINE'))
    parser.add_argument('--output', required=True, type=Path)
    arguments = parser.parse_args()
    if not arguments.engine:
        parser.error('Укажите --engine или POB2_PACKAGED_ENGINE')
    result = check(ROOT / BINARIES[arguments.target], str(Path(arguments.engine).resolve()))
    arguments.output.parent.mkdir(parents=True, exist_ok=True)
    arguments.output.write_text(json.dumps(result, indent=2), encoding='utf-8')
    print(json.dumps(result), flush=True)


if __name__ == '__main__':
    main()
