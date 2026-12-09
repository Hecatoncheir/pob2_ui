"""Проверить готовый установщик и подтверждение первого запуска Flutter."""

import argparse
from contextlib import ExitStack
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET

from check_profile import stop_installation_profiles, stop_profile_engine, temporary_profile
from release import ROOT, dart_executable, filename, version

PREVIOUS_VERSION = '0.11.0'
FIXTURES = ROOT / 'integration_test/fixtures'


def run(*args, **kwargs):
    subprocess.run([str(value) for value in args], check=True, **kwargs)


def wait_file(path, expected, timeout=45):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if path.is_file() and path.read_text().strip() == expected:
            return
        time.sleep(.2)
    raise RuntimeError(f'Не подтверждён запуск: {path}')


def stop_versions(install, environment):
    if os.name == 'nt':
        script = "Get-Process pob2_ui -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($env:POB2_CHECK_ROOT) } | Stop-Process -Force"
        run(shutil.which('pwsh') or 'powershell', '-NoProfile', '-Command', script, env=dict(environment, POB2_CHECK_ROOT=str(install)))
    else:
        processes = subprocess.check_output(['ps', '-ww', '-eo', 'pid=,args='], text=True)
        expected = str(install / 'versions') + '/'
        for line in processes.splitlines():
            pieces = line.strip().split(None, 1)
            if len(pieces) == 2 and pieces[1].startswith(expected):
                os.kill(int(pieces[0]), 15)
    time.sleep(1)


def stop_macos(bundle):
    expected = str(bundle / 'Contents/MacOS/PoB II')
    processes = subprocess.check_output(['ps', '-ww', '-eo', 'pid=,args='], text=True)
    for line in processes.splitlines():
        pieces = line.strip().split(None, 1)
        if len(pieces) == 2 and pieces[1].startswith(expected):
            os.kill(int(pieces[0]), 15)
    time.sleep(1)


def mount_macos(package, base):
    mount = base / 'mount'
    mount.mkdir()
    run('hdiutil', 'attach', package, '-readonly', '-nobrowse', '-mountpoint', mount)
    bundle = base / 'PoB II.app'
    try:
        run('ditto', mount / bundle.name, bundle)
    finally:
        run('hdiutil', 'detach', mount)
    run('codesign', '--verify', '--deep', '--strict', bundle)
    return bundle


def failed_macos_package(bundle, base):
    staging = base / 'failed-dmg'
    staging.mkdir()
    candidate = staging / bundle.name
    run('ditto', bundle, candidate)
    marker = candidate / 'Contents/Resources/pob2-engine.version'
    if marker.is_file():
        marker.write_text('v999.0.2\n', encoding='utf-8')
    else:
        source = base / 'failed.c'
        source.write_text('#include <unistd.h>\nint main(void) { sleep(60); return 0; }\n')
        run('clang', source, '-o', candidate / 'Contents/MacOS/PoB II')
    run('codesign', '--force', '--deep', '--sign', '-', candidate)
    package = base / 'failed.dmg'
    run('hdiutil', 'create', '-volname', 'PoB II', '-srcfolder', staging, '-format', 'UDZO', package)
    return package


def check_macos(package, base, data, environment):
    bundle = mount_macos(package, base)
    executable = bundle / 'Contents/MacOS/PoB II'
    process = subprocess.Popen([str(executable), '--pob-update-token', '1' * 32], env=environment)
    try:
        wait_file(data / 'updates' / ('health-' + '1' * 32 + '.ready'), 'ready')
    finally:
        process.terminate()
        process.wait(timeout=15)
    helper = bundle / 'Contents/Resources/update-macos.sh'
    arguments = ['/bin/sh', helper, package, bundle, str(process.pid), version()]
    run(*arguments, env=environment, timeout=90)
    assert Path(str(bundle) + '.previous').is_dir()
    stop_macos(bundle)
    original_digest = hashlib.sha256(executable.read_bytes()).digest()
    arguments[2] = failed_macos_package(bundle, base)
    failed = subprocess.run([str(value) for value in arguments], env=environment, timeout=90)
    assert failed.returncode != 0
    assert hashlib.sha256(executable.read_bytes()).digest() == original_digest
    stop_macos(bundle)
    print('macos-arm64: DMG, запуск, замена приложения и откат проверены')
    return executable


def progress_summary(journal):
    if not journal.is_file():
        return 'Приложение не записало начало запуска'
    for line in reversed(journal.read_text(encoding='utf-8').splitlines()):
        try:
            last = json.loads(line)
        except json.JSONDecodeError:
            continue
        elapsed = max(0, time.time() - last['timestampMs'] / 1000)
        return f"Последний этап: {last['step']}, выполнялся {elapsed:.1f} с"
    return 'Журнал запуска пуст'


def run_with_progress(command, journal, timeout, **kwargs):
    try:
        return subprocess.run(command, timeout=timeout, **kwargs)
    except subprocess.TimeoutExpired as error:
        raise RuntimeError(f'Тайм-аут после {timeout} с. {progress_summary(journal)}') from error


def run_build_check(executable, data, environment, stage):
    journal = data / f'installer-progress-{stage}.jsonl'
    try:
        result = run_with_progress(
            [str(executable)], journal, 600,
            cwd=executable.parent, env=dict(environment, POB2_UI_INSTALLER_CHECK=stage),
        )
    finally:
        if journal.is_file():
            review = ROOT / 'build/review'
            review.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(journal, review / f'{data.name}-{journal.name}')
            print(journal.read_text(encoding='utf-8'), end='', flush=True)
    output = data / f'installer-check-{stage}.json'
    if not output.is_file():
        raise RuntimeError(f'Установленное приложение не записало результат {stage}')
    report = json.loads(output.read_text(encoding='utf-8'))
    if result.returncode or 'error' in report:
        raise RuntimeError(f'Проверка {stage} завершилась ошибкой: {report}')
    return report


def prepare_profile(data, components, archives=None):
    builds = data / 'builds'
    builds.mkdir(parents=True)
    if components is not None:
        shutil.copyfile(components, data / 'components.json')
    if archives is not None:
        shutil.copytree(archives, data / 'component-downloads', copy_function=_link_or_copy)
    (data / 'pob-builds.json').write_text(
        json.dumps({'directory': str(builds), 'migrated': True}), encoding='utf-8',
    )
    return builds


def verify_reopened(executable, data, builds, environment, saved, *, restore_tree_cache=False):
    files = list(builds.glob('*.xml'))
    assert len(files) == 1 and files[0].name == saved['id']
    original = files[0].read_bytes()
    restore_env = dict(environment, POB2_UI_CHECK_TREE_CACHE='1') if restore_tree_cache else environment
    restored = run_build_check(executable, data, restore_env, 'restore')
    restored_session = restored.pop('engineSession', None)
    saved_report = dict(saved)
    saved_session = saved_report.pop('engineSession', None)
    assert restored == saved_report, (saved_report, restored)
    if saved_session is not None:
        assert restored_session == saved_session, (saved_session, restored_session)
    elif environment.get('POB2_PACKAGED_ENGINE_VERSION'):
        assert isinstance(restored_session, str) and restored_session.startswith('build-'), restored_session
    assert files[0].read_bytes() == original, 'Повторный запуск изменил XML'


def check_build(executable, base, environment, target, *, components, archives, previous, verify_link, package, upgrades):
    data = base / 'build-profile'
    native = bool(environment.get('POB2_PACKAGED_ENGINE_VERSION'))
    builds = prepare_profile(data, None if native else components, None if native else archives)
    env = dict(environment, POB2_UI_HOME=str(data), PYTHONDONTWRITEBYTECODE='1')
    if native or components is None:
        env = archive_check_environment(env, base)
    if native:
        env['POB2_UI_PYTHON'] = str(base / 'python-not-installed')
    saved = run_build_check(executable, data, env, 'save')
    assert saved['source'] == 'original-lua' and saved['level'] == 90 and saved['life'] > 0
    manifest = data / 'components.json'
    if native:
        assert not manifest.exists(), 'PoB II установил прежнюю пару компонентов'
        assert saved.get('engineSession'), 'PoB II не открыл сессию комплектного движка'
        print('Чистый профиль использует Lua через Go без Python MCP')
    else:
        if components is None:
            active = json.loads(manifest.read_text(encoding='utf-8'))['active']
            assert all(component.get('archiveSha256') for component in active.values())
        if archives is not None:
            verify_archive_reuse(data, target)
    verify_reopened(executable, data, builds, env, saved)
    print('Установленный PoB II: расчёт Lua, XML и заметки восстановлены без HTTP после перезапуска')
    if previous is not None:
        previous_components = components if native else manifest
        check_previous(target, previous, executable, base, env, previous_components,
                       verify_link, package, archives if native else None)

    for number, installer in upgrades:
        check_profile_upgrade(target, number, installer, package, base, env, archives)


def check_profile_upgrade(target, number, installer, package, base, environment, archives):
    data = base / f'upgrade-{number}'
    builds = prepare_profile(data, None, archives if number.startswith('0.') else None)
    (data / 'language.json').write_text(json.dumps({'language': 'ru'}), encoding='utf-8')
    (data / 'appearance.json').write_text(json.dumps({'materialRadius': 12}), encoding='utf-8')
    env = dict(environment, POB2_UI_HOME=str(data))
    # Старый комплект должен открыть сборку со своей версией PoB до обновления.
    old_env = dict(env, POB2_ENGINE_POB_CACHE_DIR=str(base / f'engine-cache-{number}'))
    setup = dict(env, PATH=os.environ['PATH'])
    prefix = base / f'installation-{number}'
    old_setup = dict(old_env, PATH=os.environ['PATH'])
    old = previous_executable(target, installer, prefix, old_setup, number)
    saved = run_build_check(old, data, old_env, 'save')
    original = (builds / saved['id']).read_bytes()
    settings = {name: (data / name).read_bytes() for name in ('appearance.json', 'language.json', 'pob-builds.json')}
    if number.startswith('1.'):
        assert saved.get('engineSession'), saved
        stop_profile_engine(old, data, old_setup)
    current = upgrade_in_place(target, package, prefix, old, setup)
    verify_reopened(current, data, builds, env, saved)
    assert (builds / saved['id']).read_bytes() == original, 'Обновление изменило исходный XML'
    for name, content in settings.items():
        assert (data / name).read_bytes() == content, f'Обновление изменило {name}'
    stop_profile_engine(current, data, setup)
    print(f'{target}: при обновлении {number} → {version()} сохранились XML, заметки и отчёт PoB', flush=True)


def upgrade_in_place(target, package, prefix, old, setup):
    if target == 'macos-arm64':
        bundle = old.parents[2]
        helper = bundle / 'Contents/Resources/update-macos.sh'
        run('/bin/sh', helper, package, bundle, '2147483647', version(), env=setup, timeout=120)
        stop_macos(bundle)
        assert Path(str(bundle) + '.previous').is_dir()
        return old
    if target == 'windows-x64':
        run(package, '/VERYSILENT', '/SUPPRESSMSGBOXES', '/SP-', '/NORESTART', '/DIR=' + str(prefix), env=setup)
        launcher = prefix / 'pob2_ui.exe'
    else:
        run('/bin/sh', package, '--prefix', prefix, env=setup)
        launcher = prefix / 'pob2-ui'
    run(launcher, env=setup, timeout=90)
    wait_file(prefix / 'active-version', version())
    stop_versions(prefix, setup)
    return prefix / 'versions' / version() / old.name


def verify_archive_reuse(data, target):
    journal = data / 'installer-progress-save.jsonl'
    steps = [json.loads(line)['step'] for line in journal.read_text(encoding='utf-8').splitlines()]
    for archive in ('pob.zip', f'mcp-{target}.zip'):
        assert f'Используется проверенный архив {archive}' in steps, steps


def previous_executable(target, package, base, environment, number=PREVIOUS_VERSION):
    if target == 'macos-arm64':
        base.mkdir()
        return mount_macos(package, base) / 'Contents/MacOS/PoB II'
    if target == 'windows-x64':
        run(package, '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-', '/DIR=' + str(base), env=environment)
        return base / 'versions' / number / 'pob2_ui.exe'
    run('/bin/sh', package, '--prefix', base, '--wait-pid', '2147483647', env=environment)
    return base / 'versions' / number / 'pob2_ui'


def verify_launcher_upgrade(target, old, executable, package, environment):
    if target == 'macos-arm64':
        return
    install = old.parents[2]
    if target == 'windows-x64':
        run(package, '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-',
            '/DIR=' + str(install), env=environment)
        name = 'pob2_ui.exe'
    else:
        run('/bin/sh', package, '--prefix', install, env=environment)
        name = 'pob2-ui'
    expected = executable.parents[2] / name
    assert (install / name).read_bytes() == expected.read_bytes(), 'Установщик оставил старый загрузчик'
    print('Установщик обновил прежний корневой загрузчик')


def check_previous(target, package, executable, base, environment, components, verify_link, current_package, archives=None):
    data = base / f'v{PREVIOUS_VERSION}-profile'
    builds = prepare_profile(data, components, archives)
    env = dict(environment, POB2_UI_HOME=str(data),
               POB2_UI_CHECK_FIXTURE=str(FIXTURES / 'witch_fireball.xml'))
    env.pop('POB2_UI_CHECK_CODE', None)
    setup_env = dict(env, PATH=os.environ.get('PATH', ''))
    old = previous_executable(target, package, base / f'v{PREVIOUS_VERSION}-installation', setup_env)
    saved = run_build_check(old, data, env, 'save')
    if archives is not None:
        verify_archive_reuse(data, target)
    verify_launcher_upgrade(target, old, executable, current_package, setup_env)
    prepare_cleanup_profile(data)
    before = {file.name: file.read_bytes() for file in builds.glob('*.xml')}
    saved_components = (data / 'components.json').read_bytes()
    cleaned = run_build_check(executable, data, env, 'cleanup')
    restored_fields = dict(cleaned)
    session = restored_fields.pop('engineSession', None)
    assert restored_fields == saved, (saved, restored_fields)
    assert {file.name: file.read_bytes() for file in builds.glob('*.xml')} == before
    if environment.get('POB2_PACKAGED_ENGINE_VERSION'):
        assert isinstance(session, str) and session.startswith('build-'), cleaned
        assert (data / 'components.json').read_bytes() == saved_components
    verify_reopened(executable, data, builds, env, cleaned, restore_tree_cache=True)
    assert any((data / 'tree-cache').rglob('*.png')), 'Кеш дерева не восстановлен из Lua'
    print(f'После обновления с v{PREVIOUS_VERSION}, очистки и отката совпали XML, заметки и отчёт Lua')
    check_previous_weapons(old, executable, data, env)
    if verify_link:
        link_env = dict(env, POB2_UI_CHECK_LINK=str(FIXTURES / 'witch_fireball.poblink'))
        imported = run_build_check(executable, data, link_env, 'link')
        assert imported['id'] != saved['id'] and imported['source'] == 'original-lua', imported
        assert abs(imported['dps'] - 12.817708) < 0.00001, imported
        print(f"После обновления Ведьма с pobb.in рассчитана на Lua, TotalDPS {imported['dps']}")


def check_previous_weapons(old, executable, source_data, environment):
    for weapon, expected in ((1, 15.38125), (2, 19.482916666667)):
        data = source_data.parent / f'v{PREVIOUS_VERSION}-weapon-{weapon}-profile'
        builds = prepare_profile(data, source_data / 'components.json')
        file = builds / 'Ведьма оружие.xml'
        root = ET.parse(FIXTURES / 'witch_weapon_paths.xml').getroot()
        root.find('Notes').text = 'Installer check notes'
        items = root.find('Items')
        for section in (items, items.find('ItemSet')):
            section.set('useSecondWeaponSet', 'true' if weapon == 2 else 'false')
        file.write_bytes(ET.tostring(root, encoding='utf-8', xml_declaration=True))
        settings = data / 'pob-builds.json'
        selected = json.loads(settings.read_text(encoding='utf-8'))
        selected['active'] = file.name
        settings.write_text(json.dumps(selected), encoding='utf-8')
        env = dict(environment, POB2_UI_HOME=str(data))
        saved = run_build_check(old, data, env, 'restore')
        assert saved['id'] == file.name and abs(saved['dps'] - expected) < 0.00001, saved
        verify_reopened(executable, data, builds, env, saved)
        print(f'Профиль v{PREVIOUS_VERSION}: оружие {weapon}, DPS {expected}, XML и заметки сохранены без HTTP', flush=True)


def _link_or_copy(source, target):
    try:
        return os.link(source, target)
    except OSError:
        return shutil.copy2(source, target)


def prepare_cleanup_profile(data):
    manifest = data / 'components.json'
    state = json.loads(manifest.read_text(encoding='utf-8'))
    versions = data / 'versions'
    state['previous'] = {}
    for name, install in state['active'].items():
        directory = versions / f'{name}-rollback'
        shutil.copytree(install['directory'], directory, symlinks=True, copy_function=_link_or_copy)
        state['previous'][name] = dict(install, directory=str(directory))
    manifest.write_text(json.dumps(state), encoding='utf-8')
    obsolete = versions / 'pob-obsolete'
    obsolete.mkdir()
    (obsolete / '.pob2-component.json').write_text(json.dumps({
        'schema': 1, 'component': 'pob',
        'tag': state['active']['pob']['tag'], 'commit': state['active']['pob']['commit'],
    }), encoding='utf-8')
    (obsolete / 'stale.bin').write_bytes(b'old installation')


def archive_check_environment(environment, base):
    if os.name == 'nt':
        system_path = str(Path(os.environ['SystemRoot']) / 'System32')
    else:
        helpers = base / 'system-tools'
        helpers.mkdir()
        # В GTK загрузчики изображений glycin запускаются через bubblewrap.
        bwrap = shutil.which('bwrap', path=environment.get('PATH'))
        if sys.platform == 'linux' and bwrap:
            (helpers / 'bwrap').symlink_to(bwrap)
        system_path = str(helpers)
    environment = dict(
        environment,
        PATH=system_path,
        POB2_UI_CHECK_CODE=str(FIXTURES / 'witch_fireball.pobcode'),
    )
    for key in ('POB2_UI_PYTHON', 'PYTHONHOME', 'PYTHONPATH'):
        environment.pop(key, None)
    for executable in ('git', 'python', 'python3'):
        assert shutil.which(executable, path=system_path) is None, executable
    return environment


def bad_version(current, failed):
    marker = current / 'pob2-engine.version'
    if marker.is_file():
        shutil.copytree(current, failed, symlinks=True)
        (failed / marker.name).write_text('v999.0.2\n', encoding='utf-8')
        return
    failed.mkdir()
    name = 'pob2_ui.exe' if os.name == 'nt' else 'pob2_ui'
    run(dart_executable(), 'compile', 'exe', ROOT / 'tool/fixtures/failed_candidate.dart', '-o', failed / name)


def check_bundled_engine(executable, base, environment):
    expected = environment.get('POB2_PACKAGED_ENGINE_VERSION')
    if expected is None:
        return
    engine = executable.with_name('pob2-engine.exe' if os.name == 'nt' else 'pob2-engine')
    manifest_dir = executable.parent.parent / 'Resources' if sys.platform == 'darwin' else executable.parent
    assert (manifest_dir / 'pob2-engine.version').read_text(encoding='utf-8').strip() == expected
    info = subprocess.check_output([engine, '--version', '--json'], timeout=20)
    if json.loads(info)['version'] != expected:
        raise ValueError('Версия установленного движка расходится с комплектом')
    if subprocess.run([engine, 'pob2mcp', '--help'], capture_output=True, timeout=20).returncode == 0:
        mcp = engine.with_name('pob2mcp' + engine.suffix)
        if json.loads(subprocess.check_output([mcp, '--version'], timeout=20))['version'] != expected:
            raise ValueError('Версия установленного pob2mcp расходится с комплектом')
        subprocess.check_output([mcp, '--help'], stderr=subprocess.STDOUT, timeout=20)
    flags = ['--profile', 'installer', '--runtime-dir', base / 'engine-runtime', '--data-dir', base / 'engine-data']
    env = environment
    try:
        run(engine, 'session', 'create', *flags, '--start-server',
            '--session', 'smoke', '--name', 'Installer', '--request-id', 'installer',
            '--timeout', '5m', env=env, timeout=330)
    finally:
        run(engine, 'shutdown', *flags, env=env, timeout=30)


def check(target, *, build_check=False, components=None, archives=None, package=None, previous=None, verify_link=False, upgrades=()):
    number = version()
    if previous is not None and not previous.is_file():
        raise FileNotFoundError(previous)
    package = package or ROOT / 'build/packages' / filename(number, target)
    options = dict(components=components, archives=archives, previous=previous,
                   verify_link=verify_link, package=package, upgrades=upgrades)
    with temporary_profile('pob2-install-check-') as base, ExitStack() as cleanup:
        install = base / 'PoB II'
        data = base / 'data'
        environment = dict(os.environ, POB2_UI_HOME=str(data))
        environment.pop('POB2_UI_INSTALLER_CHECK', None)
        environment.pop('POB2_ENGINE_EXECUTABLE', None)
        if not environment.get('POB2_PACKAGED_ENGINE_VERSION'):
            environment['POB2_PACKAGED_ENGINE_VERSION'] = (ROOT / 'tool/engine-release.txt').read_text().strip()
        environment['POB2_ENGINE_POB_CACHE_DIR'] = str(base / 'engine-cache')
        if target == 'linux-x64':
            environment['XDG_DATA_HOME'] = str(base / 'xdg-data')
            environment['HOME'] = str(base / 'home')
        if target == 'macos-arm64':
            executable = check_macos(package, base, data, environment)
            cleanup.callback(stop_installation_profiles, executable, base, environment)
            check_bundled_engine(executable, base, environment)
            if build_check:
                check_build(executable, base, environment, target, **options)
            return
        if target == 'windows-x64':
            run(package, '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-', '/RELAUNCH', '/DIR=' + str(install), env=environment)
            binary = 'pob2_ui.exe'
        else:
            run('/bin/sh', package, '--prefix', install, '--wait-pid', '2147483647', '--relaunch', env=environment)
            binary = 'pob2-ui'
        marker = json.loads((install / 'pob2-install.json').read_text())
        assert marker['id'] == 'dev.hecatoncheir.pob2Ui'
        wait_file(install / 'active-version', number)
        stop_versions(install, environment)
        # Отсутствующий кандидат должен вернуть рабочую версию.
        (install / 'pending-version').write_text('999.0.0')
        run(install / binary, env=environment)
        assert (install / 'active-version').read_text().strip() == number
        assert not (install / 'pending-version').exists()
        assert '999.0.0' in (install / 'update.log').read_text(encoding='utf-8')
        stop_versions(install, environment)
        bad_version(install / 'versions' / number, install / 'versions/999.0.2')
        (install / 'pending-version').write_text('999.0.2')
        run(install / binary, env=environment, timeout=45)
        assert (install / 'active-version').read_text().strip() == number
        assert not (install / 'pending-version').exists()
        assert '999.0.2' in (install / 'update.log').read_text(encoding='utf-8')
        stop_versions(install, environment)
        # Загрузчик должен найти новую версию без pending-version.
        candidate = '999.0.1'
        shutil.copytree(install / 'versions' / number, install / 'versions' / candidate, symlinks=True)
        run(install / binary, env=environment)
        assert (install / 'active-version').read_text().strip() == candidate
        assert (install / 'previous-version').read_text().strip() == number
        stop_versions(install, environment)
        # Устаревший маркер не должен понизить уже работающую новую версию.
        (install / 'pending-version').write_text(number)
        run(install / binary, env=environment)
        assert (install / 'active-version').read_text().strip() == candidate
        assert not (install / 'pending-version').exists()
        stop_versions(install, environment)
        run(install / binary, '--rollback', env=environment)
        assert (install / 'active-version').read_text().strip() == number
        stop_versions(install, environment)
        run(install / binary, env=environment)
        assert (install / 'active-version').read_text().strip() == number
        stop_versions(install, environment)
        executable = install / 'versions' / number / ('pob2_ui.exe' if os.name == 'nt' else 'pob2_ui')
        cleanup.callback(stop_installation_profiles, executable, base, environment)
        check_bundled_engine(executable, base, environment)
        if build_check:
            check_build(executable, base, environment, target, **options)
    print(f'{target}: установщик и настоящий запуск проверены')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--target', required=True)
    parser.add_argument('--build-check', action='store_true', help='Проверить сохранение и восстановление сборки')
    inputs = parser.add_mutually_exclusive_group()
    inputs.add_argument('--components', type=Path, help='Манифест уже скачанной пары для проверки сборки')
    inputs.add_argument('--archives', type=Path, help='Каталог архивов из prepare_legacy_profile.dart --install --keep-archives')
    parser.add_argument('--package', type=Path, help='Путь к готовому установщику')
    parser.add_argument('--upgrade-from', action='append', default=[], metavar='VERSION',
                        help='Проверить обновление из дополнительного установщика в каталоге --previous')
    parser.add_argument('--previous', type=Path, help=f'Каталог с установщиком v{PREVIOUS_VERSION} для проверки обновления')
    parser.add_argument('--verify-link', action='store_true', help='Импортировать Ведьму с pobb.in после обновления')
    args = parser.parse_args()
    if args.upgrade_from and not args.previous:
        parser.error('--upgrade-from требует --previous')
    if args.verify_link and not args.previous:
        parser.error('--verify-link требует --previous')
    check(
        args.target,
        build_check=args.build_check or args.components is not None or args.archives is not None or args.previous is not None,
        components=args.components,
        archives=args.archives,
        package=args.package.resolve() if args.package else None,
        upgrades=[(n, (args.previous / filename(n, args.target)).resolve()) for n in args.upgrade_from],
        previous=(args.previous / filename(PREVIOUS_VERSION, args.target)).resolve() if args.previous else None,
        verify_link=args.verify_link,
    )
