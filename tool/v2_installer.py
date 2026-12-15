"""Сборка и приёмка установщика v2 во временном каталоге."""
import argparse
import os
from pathlib import Path
import plistlib
import subprocess

import release
from check_installer import mount_macos
from v2_accept import PROGRAMS, run_stage, shutdown
from check_profile import temporary_profile
from v2_bundle import build_version, digest, require

BUILDERS = {"linux-x64": release.linux, "windows-x64": release.windows, "macos-arm64": release.macos}


def install(package, root):
    if package.suffix == ".run":
        env = dict(os.environ, XDG_DATA_HOME=str(root.parent / "xdg"))
        subprocess.run(["sh", package, "--prefix", root], check=True, env=env, timeout=120)
        require(not list((root / "versions").glob(".stage-*")), "Остались файлы распаковки")
        return root / "pob2-ui"
    require(os.environ.get("RUNNER_ENVIRONMENT") == "github-hosted",
            "Тихая проверка Inno Setup доступна на одноразовой машине GitHub")
    subprocess.run([package, "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/SP-",
                    f"/DIR={root}"], check=True, timeout=180)
    return root / "pob2_ui.exe"


def missing_update(number):
    # Откат проверяется только для версии новее активной. Понижение загрузчик пропускает.
    series, patch = number.split("-", 1)[0].rsplit(".", 1)
    return f"{series}.{int(patch) + 1}"


def check_desktop(package, number, base, home):
    root = base / "PoB II"
    launcher = install(package, root)
    active = root / "active-version"
    pending = root / "pending-version"
    target = root / "versions" / number
    engine = "pob2-engine" + launcher.suffix
    require(pending.read_text() == number, "Установщик не выбрал новую версию")
    # Моделируем предыдущую установку тем же комплектом, без загрузки старой ветки.
    previous = "2.0.0-dev.1"
    old = target.with_name(previous)
    target.rename(old)
    pending.write_text(previous)
    try:
        saved = run_stage(launcher, home, "save")
        require(active.read_text() == previous, "Нет подтверждения первого запуска")
    finally:
        shutdown(old / engine, home)
    install(package, root)
    try:
        require(run_stage(launcher, home, "restore") == saved, "Потерян профиль после установки")
        require(active.read_text() == number, "Версия не активирована")
        require((root / "previous-version").read_text() == previous, "Утрачен предыдущий номер")
        candidate = missing_update(number)
        pending.write_text(candidate)
        require(run_stage(launcher, home, "cleanup") == saved, "Не сработал возврат к рабочей версии")
        require(active.read_text() == number and not pending.exists(), "Сбой выбора версии")
        require(candidate in (root / "rejected-versions.json").read_text(), "Сбой не зарегистрирован")
    finally:
        shutdown(target / engine, home)


def check_macos(package, base, home):
    bundle = mount_macos(package, base)
    program = bundle / PROGRAMS["macos-arm64"]
    engine = program.with_name("pob2-engine")
    try:
        saved = run_stage(program, home, "save")
        shutdown(engine, home)
        version = plistlib.loads((bundle / "Contents/Info.plist").read_bytes())["CFBundleShortVersionString"]
        with subprocess.Popen(["/usr/bin/true"]) as stopped:
            stopped.wait()
        script = bundle / "Contents/Resources/update-macos.sh"
        command = ["sh", script, package, bundle, str(stopped.pid), version]
        result = run_stage(program, home, "restore", command=command)
        require(bundle.with_suffix(".app.previous").is_dir(), "Не создана резервная копия приложения")
        require(saved == result == run_stage(program, home, "cleanup"), "Профиль изменился")
    finally:
        if engine.exists():
            shutdown(engine, home)


def build_and_accept(target, output):
    number = build_version()
    output.mkdir(exist_ok=True, parents=True)
    package = output / release.filename(number, target)
    BUILDERS[target](number, output)
    checksum = digest(package)
    with temporary_profile("v2-i-") as base:
        home = base / "profile"
        home.mkdir()
        if target == "macos-arm64":
            check_macos(package, base, home)
        else:
            check_desktop(package, number, base, home)
    require(digest(package) == checksum, "Контрольная сумма установщика изменилась")
    package.with_name(package.name + ".sha256").write_text(f"{checksum}  {package.name}\n", encoding="ascii")
    print(package.name, checksum, flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=BUILDERS)
    parser.add_argument("--output", type=Path, default=Path("build/packages"))
    args = parser.parse_args()
    build_and_accept(args.target, args.output.resolve())
