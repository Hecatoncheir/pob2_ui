"""Проверка обновления между двумя локальными установщиками Linux."""

import argparse
from pathlib import Path
import re
import time

from check_profile import temporary_profile
from v2_accept import run_stage, shutdown
from v2_bundle import digest, require
from v2_installer import install, missing_update


def verify(package):
    match = re.fullmatch(r'pob2-ui-(\d+\.\d+\.\d+)-linux-x64\.run', package.name)
    require(match, 'Ожидался установщик стабильной версии Linux')
    checksum = package.with_name(package.name + '.sha256')
    fields = checksum.read_text(encoding='ascii').split()
    require(fields == [digest(package), package.name], 'Не совпадает SHA-256 или имя установщика')
    return match[1]


def launch(root, home, stage, version):
    start = time.perf_counter()
    try:
        result = run_stage(root / 'pob2-ui', home, stage)
        require((root / 'active-version').read_text() == version, 'Запущен другой выпуск')
        print(f'{version} · {stage} · {time.perf_counter() - start:.2f} с', flush=True)
        return result
    finally:
        shutdown(root / 'versions' / version / 'pob2-engine', home)


def upgrade(previous, current):
    old, new = verify(previous), verify(current)
    require(tuple(map(int, new.split('.'))) > tuple(map(int, old.split('.'))),
            'Укажите сначала старую, затем новую версию')
    with temporary_profile('pob2-upgrade-') as base:
        root = base / 'PoB II'
        home = base / 'profile'
        home.mkdir()
        install(previous, root)
        saved = launch(root, home, 'save', old)
        install(current, root)
        require(launch(root, home, 'restore', new) == saved, 'Профиль изменился после обновления')
        require((root / 'previous-version').read_text() == old, 'Нет ссылки на прежнюю версию')
        pending = root / 'pending-version'
        candidate = missing_update(new)
        pending.write_text(candidate)
        require(launch(root, home, 'cleanup', new) == saved, 'Профиль изменился при откате')
        require(not pending.exists(), 'Не сброшена нерабочая версия')
        require(candidate in (root / 'rejected-versions.json').read_text(),
                'Нет записи о неудачном запуске')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('previous', type=Path)
    parser.add_argument('current', type=Path)
    args = parser.parse_args()
    upgrade(args.previous.resolve(), args.current.resolve())
