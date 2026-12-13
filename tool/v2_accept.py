"""Приёмка автономной мастерской в новом временном профиле."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

from v2_bundle import BUNDLES, ROOT, require

PROGRAMS = {
    "linux-x64": "pob2_ui",
    "windows-x64": "pob2_ui.exe",
    "macos-arm64": "Contents/MacOS/PoB II",
}


def wait_for_report(output):
    deadline = time.monotonic() + 90
    while time.monotonic() < deadline:
        try:
            return json.loads(output.read_text(encoding="utf-8"))
        except (FileNotFoundError, PermissionError, json.JSONDecodeError):
            time.sleep(0.2)
    raise TimeoutError(f"Нет отчёта {output.name}")


def run_stage(program, home, stage, *, command=None):
    env = {k: v for k, v in os.environ.items() if not k.startswith("POB2_")}
    env.update(POB2_UI_HOME=str(home), POB2_UI_INSTALLER_CHECK=stage, POB2_UI_CHECK_TREE_CACHE="1")
    output = home / f"installer-check-{stage}.json"
    output.unlink(missing_ok=True)
    app = subprocess.run(command or [program, "--offline"], env=env, cwd=home, timeout=180)
    require(app.returncode == 0 or output.is_file(), f"Сбой запуска {stage}, код {app.returncode}")
    result = wait_for_report(output)
    if app.returncode != 0 or "error" in result:
        print((home / f"installer-progress-{stage}.jsonl").read_text(encoding="utf-8"))
        raise ValueError(result)
    require(result.get("engineSession") and result["source"] == "ggg-native", "Нет сессии GGG")
    require(result["life"] == 1160 and result["level"] == 90, f"Неверные показатели {result}")
    require(abs(result["dps"] - 65.8) < 1e-8, f"Неверный урон {result}")
    print(stage, result, flush=True)
    return result


def shutdown(engine, home):
    subprocess.run([engine, "shutdown", "--profile", "pob2-ui",
                    "--runtime-dir", home / "engine-run", "--data-dir", home / "engine-data"],
                   cwd=home, timeout=20, check=False)


def accept(program):
    with tempfile.TemporaryDirectory(prefix="v2-") as directory:
        home = Path(directory)
        engine = program.with_name("pob2-engine" + program.suffix)
        try:
            saved = run_stage(program, home, "save")
            for stage in ("restore", "cleanup"):
                current = run_stage(program, home, stage)
                require(saved == current, f"Сборка изменилась на этапе {stage}")
        finally:
            shutdown(engine, home)


if __name__ == "__main__":
    target = sys.argv[1]
    accept(ROOT / "build" / BUNDLES[target] / PROGRAMS[target])
