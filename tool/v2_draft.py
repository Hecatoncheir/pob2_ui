"""Перенос проверенных комплектов из CI в существующий черновик выпуска."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile


def api(path):
    return json.loads(subprocess.check_output(["gh", "api", f"repos/{os.environ['GITHUB_REPOSITORY']}/{path}"]))


def require(ok, message):
    if not ok:
        raise ValueError(message)


def verify_run(tag, run_id):
    run = api(f"actions/runs/{run_id}")
    require(run["path"] == ".github/workflows/v2.yml" and run["event"] == "push",
            "Нужна сборка из сценария v2 по тегу")
    require(run["head_branch"] == tag and run["head_sha"] == api(f"commits/{tag}")["sha"],
            "Тег и исходники сборки не совпали")
    require(run["conclusion"] == "success", "Проверки на трёх ОС не завершены успешно")


def draft(tag, release_id):
    release = api(f"releases/{release_id}")
    require(release["tag_name"] == tag and release["draft"], "Ожидается черновик для выбранного тега")
    require(release["prerelease"] == ("-rc." in tag), "Статус черновика не соответствует тегу")
    return {f["name"]: f["digest"] for f in release["assets"]}


def checksums(root, number):
    files = {}
    for platform, extension in [("linux-x64", ".run"), ("windows-x64", "-setup.exe"), ("macos-arm64", ".dmg")]:
        directory = root / f"pob2-v2-{platform}"
        for name in [f"pob2-{number}-{platform}.tar.gz", f"pob2-ui-{number}-{platform}{extension}"]:
            binary = directory / name
            manifest = directory / (name + ".sha256")
            digest = sha256(binary)
            require(manifest.read_text(encoding="ascii").strip() == f"{digest}  {name}",
                    f"Не совпала контрольная сумма {name}")
            files[binary] = "sha256:" + digest
            files[manifest] = "sha256:" + sha256(manifest)
    return files


def sha256(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def stage(tag, run, release):
    require(re.fullmatch(r"v[23]\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)(?:-rc\.[1-9]\d*)?", tag), "Нужен тег выпуска или кандидата v2 либо v3")
    require(type(run) is int and type(release) is int, "Нужны номера запуска и черновика")
    verify_run(tag, run)
    draft(tag, release)
    repo = os.environ["GITHUB_REPOSITORY"]
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(["gh", "run", "download", str(run), "--repo", repo, "--dir", tmp], check=True)
        files = checksums(Path(tmp), tag[1:])
        expected = {p.name: digest for p, digest in files.items()}
        existing = draft(tag, release)
        require(existing.items() <= expected.items(), "В черновике есть посторонние или изменённые файлы")
        missing = [p for p in files if p.name not in existing]
        if missing:
            subprocess.run(["gh", "release", "upload", tag, "--repo", repo, *missing], check=True)
        require(draft(tag, release) == expected, "Состав черновика отличается от проверенных пакетов")
        print(json.dumps(expected, indent=2))


if __name__ == "__main__":
    stage(os.environ["RELEASE_TAG"], int(os.environ["BUILD_RUN"]), int(os.environ["DRAFT_ID"]))
