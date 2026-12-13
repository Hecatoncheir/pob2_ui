"""Приёмка автономной мастерской в новом временном профиле."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

from v2_bundle import BUNDLES, ROOT, require

PROGRAMS = {
    "linux-x64": "pob2_ui",
    "windows-x64": "pob2_ui.exe",
    "macos-arm64": "Contents/MacOS/PoB II",
}


def run_stage(program, home, stage):
    env = {k: v for k, v in os.environ.items() if not k.startswith("POB2_")}
    env.update(POB2_UI_HOME=str(home), POB2_UI_INSTALLER_CHECK=stage, POB2_UI_CHECK_TREE_CACHE="1")
    app = subprocess.run([program, "--offline"], env=env, cwd=program.parent, timeout=100)
    output = home / f"installer-check-{stage}.json"
    require(output.is_file(), f"Приложение не оставило результат этапа {stage}, код {app.returncode}")
    result = json.loads(output.read_text(encoding="utf-8"))
    if app.returncode != 0 or "error" in result:
        print((home / f"installer-progress-{stage}.jsonl").read_text(encoding="utf-8"))
        raise ValueError(result)
    require(result.get("engineSession") and result["source"] == "ggg-native", "Нет сессии GGG")
    require(result["life"] == 1160 and result["level"] == 90, f"Неверные показатели {result}")
    require(result["dps"] == 58.75, f"Неверный урон {result}")
    print(stage, result, flush=True)
    return result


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
            subprocess.run([engine, "shutdown", "--profile", "pob2-ui",
                            "--runtime-dir", home / "engine-run", "--data-dir", home / "engine-data"],
                           timeout=20, check=False)


if __name__ == "__main__":
    target = sys.argv[1]
    accept(ROOT / "build" / BUNDLES[target] / PROGRAMS[target])
