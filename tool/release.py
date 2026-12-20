"""Проверка версии, сборка установщиков и подготовка неизменяемого релиза."""

import argparse
import hashlib
import io
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import tarfile
import tempfile

ROOT = Path(__file__).resolve().parents[1]
TARGETS = ('windows-x64', 'macos-arm64', 'linux-x64')


def version(root=ROOT, *, tag=None):
    if tag is None:
        tag = os.environ.get('POB2_RELEASE_TAG') or None
    if tag is not None:
        if not re.fullmatch(r'v1\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)', tag):
            raise ValueError('Нужен стабильный тег v1.X.Y')
        return tag[1:]
    source = (root / 'pubspec.yaml').read_text(encoding='utf-8')
    match = re.search(r'^version: (\d+\.\d+\.\d+)\+(\d+)\s*$', source, re.M)
    if not match:
        raise ValueError('Нужна версия x.y.z+build в pubspec.yaml')
    return match[1]


def entry(text, number):
    value = re.escape(number)
    heading = rf'^##[ \t]+(?:\[v?{value}\]|v?{value})(?:[ \t]+[-—][ \t]+\d{{4}}-\d{{2}}-\d{{2}})?[ \t]*\r?$'
    match = re.search(heading, text, re.M)
    if not match:
        return ''
    body = re.split(r'^## ', text[match.end():], maxsplit=1, flags=re.M)[0].strip()
    return body + '\n' if body else ''


def filename(number, target):
    suffix = {'windows-x64': 'windows-x64-setup.exe', 'macos-arm64': 'macos-arm64.dmg', 'linux-x64': 'linux-x64.run'}
    return f'pob2-ui-{number}-{suffix[target]}'


def prepare(tag, directory, root=ROOT):
    number = version(root, tag=tag)
    changelog = root / 'CHANGELOG.md'
    notes = entry(changelog.read_text(encoding='utf-8'), number) if changelog.exists() else ''
    packages = [directory / filename(number, target) for target in TARGETS]
    for package in packages:
        if not package.is_file() or package.stat().st_size == 0:
            raise ValueError(f'Нет установщика: {package.name}')
    lines = []
    for package in packages:
        with package.open('rb') as stream:
            lines.append(hashlib.file_digest(stream, 'sha256').hexdigest() + '  ' + package.name)
    (directory / 'SHA256SUMS').write_text('\n'.join(lines) + '\n', encoding='utf-8')
    (directory / 'RELEASE_NOTES.md').write_text(notes, encoding='utf-8')


def run(*arguments):
    subprocess.run([str(value) for value in arguments], check=True, cwd=ROOT)


def dart_executable():
    dart = shutil.which('dart')
    if not dart:
        raise ValueError('Не найден Dart SDK')
    if sys.platform == 'win32' and Path(dart).suffix.lower() in {'.bat', '.cmd'}:
        dart = Path(dart).parent / 'cache/dart-sdk/bin/dart.exe'
    return dart


def launcher(destination):
    dart = dart_executable()
    run(dart, 'compile', 'exe', 'tool/launcher.dart', '-o', destination)
    if sys.platform == 'win32':
        # Стабильный запускатель не открывает консольное окно.
        data = bytearray(destination.read_bytes())
        offset = struct.unpack_from('<I', data, 0x3c)[0]
        if data[offset:offset + 4] != b'PE\0\0':
            raise ValueError('Запускатель не является PE-файлом')
        struct.pack_into('<H', data, offset + 24 + 68, 2)
        destination.write_bytes(data)


def windows(number, output):
    compiled = ROOT / 'build/launcher.exe'
    launcher(compiled)
    compiler = shutil.which('iscc') or str(Path(os.environ.get('ProgramFiles(x86)', 'C:/Program Files (x86)')) / 'Inno Setup 6/ISCC.exe')
    run(compiler, f'/DAppVersion={number}', f'/DBundleDir={ROOT / "build/windows/x64/runner/Release"}',
        f'/DLauncherFile={compiled}', f'/DOutputDir={output}', 'installer/pob2_ui.iss')


def linux(number, output):
    compiled = ROOT / 'build/pob2-ui'
    launcher(compiled)
    payload = io.BytesIO()
    with tarfile.open(fileobj=payload, mode='w:gz') as archive:
        archive.add(ROOT / 'build/linux/x64/release/bundle', arcname='bundle')
        archive.add(compiled, arcname='pob2-ui')
    header = (ROOT / 'installer/linux-header.sh').read_text(encoding='utf-8').replace('@VERSION@', number)
    package = output / filename(number, 'linux-x64')
    package.write_bytes(header.encode('utf-8') + payload.getvalue())
    package.chmod(0o755)


def macos(number, output):
    bundle = ROOT / 'build/macos/Build/Products/Release/PoB II.app'
    resources = bundle / 'Contents/Resources'
    (resources / 'pob2-install.json').write_text(json.dumps({'schema': 1, 'id': 'dev.hecatoncheir.pob2Ui', 'kind': 'macos-dmg'}), encoding='utf-8')
    shutil.copy2(ROOT / 'installer/update-macos.sh', resources)
    identity = os.environ.get('MACOS_SIGN_IDENTITY', '-')
    run('/usr/bin/codesign', '--force', '--deep', '--sign', identity, bundle)
    run('/usr/bin/codesign', '--verify', '--deep', '--strict', bundle)
    with tempfile.TemporaryDirectory(prefix='pob2-dmg-') as temporary:
        staging = Path(temporary)
        run('/usr/bin/ditto', bundle, staging / bundle.name)
        (staging / 'Applications').symlink_to('/Applications')
        run('/usr/bin/hdiutil', 'create', '-volname', 'PoB II', '-srcfolder', staging, '-format', 'UDZO', output / filename(number, 'macos-arm64'))


def verify_engine(binary, tag):
    info = json.loads(subprocess.check_output([binary, '--version'], timeout=10))
    if not isinstance(info, dict) or info.get('version') != tag:
        raise ValueError(f'Бинарник PoB2Engine не подтвердил версию {tag}')


def stage_mcp(engine):
    mcp = engine.with_name('pob2mcp' + engine.suffix)
    help_result = subprocess.run([engine, 'pob2mcp', '--help'], capture_output=True, timeout=10)
    if help_result.returncode != 0:
        mcp.unlink(missing_ok=True)
        return
    with tempfile.TemporaryDirectory(dir=engine.parent) as temporary:
        staged = Path(temporary) / mcp.name
        shutil.copy2(engine, staged)
        subprocess.run([staged, '--help'], check=True, capture_output=True, timeout=10)
        staged.replace(mcp)


def stage_engine(target, binary=None, tag=None, root=ROOT):
    folders = {
        'windows-x64': 'build/windows/x64/runner/Release',
        'linux-x64': 'build/linux/x64/release/bundle',
        'macos-arm64': 'build/macos/Build/Products/Release/PoB II.app/Contents/MacOS',
    }
    name = 'pob2-engine.exe' if target == 'windows-x64' else 'pob2-engine'
    destination = root / folders[target] / name
    manifest_dir = destination.parent.parent / 'Resources' if target == 'macos-arm64' else destination.parent
    manifest = manifest_dir / 'pob2-engine.version'
    if tag is None:
        tag = (root / 'tool/engine-release.txt').read_text(encoding='ascii').strip()
    if not re.fullmatch(r'v[0-9]+\.[0-9]+\.[0-9]+(?:-rc\.[0-9]+)?', tag):
        raise ValueError('Для включённого движка нужен тег выпуска')
    if binary is None:
        if not destination.is_file() or not manifest.is_file():
            raise ValueError('В сборке нет комплектного движка. Укажите --engine-binary.')
        if manifest.read_text(encoding='utf-8').strip() != tag:
            raise ValueError('Версия в pob2-engine.version расходится с ожидаемой. Укажите --engine-binary.')
        verify_engine(destination, tag)
        stage_mcp(destination)
        return
    with tempfile.TemporaryDirectory(dir=destination.parent) as temporary:
        staged = Path(temporary) / name
        shutil.copy2(binary, staged)
        staged.chmod(0o755)
        verify_engine(staged, tag)
        staged.replace(destination)
    stage_mcp(destination)
    manifest.write_text(tag + '\n', encoding='utf-8')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tag')
    parser.add_argument('--check-only', action='store_true')
    parser.add_argument('--package', choices=TARGETS)
    parser.add_argument('--engine-binary', type=Path)
    parser.add_argument('--engine-version')
    parser.add_argument('--artifacts', type=Path, default=ROOT / 'build/packages')
    args = parser.parse_args()
    if args.check_only:
        version(tag=args.tag)
    elif args.package:
        number = version(tag=args.tag)
        stage_engine(args.package, args.engine_binary, args.engine_version)
        args.artifacts.mkdir(parents=True, exist_ok=True)
        {'windows-x64': windows, 'linux-x64': linux, 'macos-arm64': macos}[args.package](number, args.artifacts.resolve())
    else:
        prepare(args.tag, args.artifacts)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, subprocess.SubprocessError) as failure:
        raise SystemExit(f'Ошибка выпуска: {failure}')
