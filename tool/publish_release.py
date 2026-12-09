"""Опубликовать проверенные установщики тега, возобновляя незавершённый черновик."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess

from release import ROOT, TARGETS, filename, version

RELEASES = 'repos/{owner}/{repo}/releases'
MANIFEST = 'SHA256SUMS'


def api(path, *flags, method='GET', body=None):
    command = ['gh', 'api', path, '--method', method, *flags]
    if body is None:
        return json.loads(subprocess.check_output(command))
    return json.loads(subprocess.check_output(command + ['--input', '-'], input=json.dumps(body).encode()))


def check_remote_tag(tag, commit):
    ref = 'refs/tags/' + tag
    output = subprocess.check_output(['git', 'ls-remote', '--exit-code', 'origin', ref, ref + '^{}'], text=True)
    refs = {name: sha for sha, name in (line.split() for line in output.splitlines())}
    if refs.get(ref + '^{}', refs.get(ref)) != commit:
        raise ValueError(f'Удалённый тег {tag} указывает на другой коммит')


def manifest_hashes(data, names):
    hashes = {}
    for line in data.decode('ascii').splitlines():
        match = re.fullmatch(r'([0-9a-f]{64}) [ *](.+)', line)
        if not match or match[2] in hashes:
            raise ValueError(f'Неверная или повторная запись {MANIFEST}: {line!r}')
        hashes[match[2]] = 'sha256:' + match[1]
    if hashes.keys() != set(names):
        raise ValueError(f'{MANIFEST} должен содержать три установщика этого выпуска')
    hashes[MANIFEST] = 'sha256:' + hashlib.sha256(data).hexdigest()
    return hashes


def local_hashes(directory, names):
    hashes = manifest_hashes((directory / MANIFEST).read_bytes(), names)
    for name in names:
        with (directory / name).open('rb') as stream:
            digest = hashlib.file_digest(stream, 'sha256').hexdigest()
        if 'sha256:' + digest != hashes[name] or (directory / name).stat().st_size == 0:
            raise ValueError(f'Локальный установщик пуст или не совпадает с {MANIFEST}: {name}')
    return hashes


def asset_hashes(release):
    files = release['assets']
    hashes = {a['name']: a.get('digest') if a['state'] == 'uploaded' and a['size'] else None for a in files}
    if len(hashes) != len(files):
        raise ValueError('В выпуске есть файлы с одинаковым именем')
    return hashes


def verify_published(release, names):
    if release['draft'] or release['prerelease']:
        raise ValueError('Ожидался опубликованный стабильный выпуск')
    assets = {asset['name']: asset for asset in release['assets']}
    if assets.keys() != {*names, MANIFEST}:
        raise ValueError('Опубликован неполный или неожиданный набор файлов')
    path = f"{RELEASES}/assets/{assets[MANIFEST]['id']}"
    data = subprocess.check_output(['gh', 'api', path, '-H', 'Accept: application/octet-stream'])
    if asset_hashes(release) != manifest_hashes(data, names):
        raise ValueError(f'Контрольные суммы GitHub не совпадают с опубликованным {MANIFEST}')


def previous_release(releases, tag, commit):
    ancestors = set(subprocess.check_output(['git', 'tag', '--merged', commit], text=True).splitlines())
    current = tuple(map(int, tag[1:].split('.')))
    candidates = []
    for release in releases:
        candidate = release['tag_name']
        if release['draft'] or release['prerelease'] or candidate not in ancestors:
            continue
        if re.fullmatch(r'v(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}', candidate):
            number = tuple(map(int, candidate[1:].split('.')))
            if number < current:
                candidates.append((number, candidate))
    return max(candidates, default=((), None))[1]


def release_notes(directory, releases, tag, commit):
    notes = (directory / 'RELEASE_NOTES.md').read_bytes().decode('utf-8')
    if not notes.strip():
        body = {'tag_name': tag, 'target_commitish': commit}
        previous = previous_release(releases, tag, commit)
        if previous:
            body['previous_tag_name'] = previous
        notes = api(RELEASES + '/generate-notes', method='POST', body=body)['body']
    components = (ROOT / 'lib/data/engine_components.dart').read_text(encoding='utf-8')
    match = re.search(r"^const _defaultPobTag = '(v\d+\.\d+\.\d+)';$", components, re.M)
    if match is None:
        raise ValueError('Не найдена закреплённая версия исходного PoB')
    pob = match[1]
    source = f'https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/releases/tag/{pob}'
    return f'Исходный Path of Building PoE2 — [{pob}]({source}).\n\n{notes}'


def sync_draft(release, tag, directory, hashes):
    actual = asset_hashes(release)
    if actual.keys() - hashes.keys():
        raise ValueError('В черновике есть посторонние файлы')
    pending = [directory / name for name, digest in hashes.items() if actual.get(name) != digest]
    if pending:
        # Заменять можно только файлы черновика. Повтор после обрыва догрузит остаток.
        subprocess.run(['gh', 'release', 'upload', tag, *pending, '--clobber'], check=True)
    return api(f"{RELEASES}/{release['id']}")


def finish_draft(release_id, tag, commit, directory, hashes, metadata):
    path = f'{RELEASES}/{release_id}'
    release = api(path)
    if release['tag_name'] != tag or release['prerelease']:
        raise ValueError('Черновик не соответствует тегу стабильного выпуска')
    if not release['draft']:
        return release
    release = sync_draft(release, tag, directory, hashes)
    if not release['draft']:
        return release
    if release['tag_name'] != tag or asset_hashes(release) != hashes:
        raise ValueError('Файлы черновика не совпадают с проверенными установщиками')
    check_remote_tag(tag, commit)
    api(path, method='PATCH', body={**metadata, 'draft': False})
    release = api(path)
    if asset_hashes(release) != hashes:
        raise ValueError('После публикации контрольные суммы установщиков изменились')
    return release


def publish(tag, commit, directory):
    number = version(tag=tag)
    if subprocess.check_output(['git', 'rev-parse', 'HEAD'], text=True).strip() != commit:
        raise ValueError('Рабочая копия открыта на другом коммите')
    check_remote_tag(tag, commit)
    names = [filename(number, target) for target in TARGETS]
    hashes = local_hashes(directory, names)
    pages = api(RELEASES + '?per_page=100', '--paginate', '--slurp')
    releases = [release for page in pages for release in page]
    matches = [release for release in releases if release['tag_name'] == tag]
    if len(matches) > 1:
        raise ValueError(f'Для {tag} найдено несколько выпусков')
    release = matches[0] if matches else None
    if release and not release['draft']:
        verify_published(release, names)
        return
    metadata = {'name': f'{tag} — PoB II', 'body': release_notes(directory, releases, tag, commit)}
    if release is None:
        release = api(RELEASES, method='POST', body={**metadata, 'tag_name': tag, 'target_commitish': commit, 'draft': True})
    release = finish_draft(release['id'], tag, commit, directory, hashes, metadata)
    if release['tag_name'] != tag:
        raise ValueError('Опубликован другой тег')
    verify_published(release, names)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('tag')
    parser.add_argument('commit')
    parser.add_argument('directory', type=Path)
    args = parser.parse_args()
    try:
        publish(args.tag, args.commit, args.directory)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        raise SystemExit(f'Ошибка публикации: {error}') from error
