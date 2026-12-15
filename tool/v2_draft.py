"""Перенос проверенных комплектов из CI в существующий черновик выпуска."""
import base64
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


def release_source(run):
    branch, commit = run["head_branch"], run["head_sha"]
    # В проверке 6.0.0 предлагалось понижение версии до 5.999.999.
    # Разрешён только проверенный коммит с исправлением двух тестов установщика.
    if branch != "main" or commit != "9fcf587f888a2a6c0bf64ee79271e46854d1e7e2":
        return branch, commit
    change = api(f"commits/{commit}")
    files = {f["filename"] for f in change["files"] if f["status"] == "modified"}
    require(len(change["files"]) == 2 and files == {"tool/v2_installer.py", "tool/accept_upgrade.py"},
            "В повторной сборке менялись исходники приложения")
    parent, = change["parents"]
    return "v6.0.0", parent["sha"]


def verify_run(tag, run_id, macos=None):
    run = api(f"actions/runs/{run_id}")
    require(run["path"] == ".github/workflows/v2.yml" and run["event"] == "push",
            "Нужна сборка из сценария v2 по тегу")
    require(release_source(run) == (tag, api(f"commits/{tag}")["sha"]),
            "Тег и исходники сборки не совпали")
    if macos is None:
        require(run["conclusion"] == "success", "Проверки на трёх ОС не завершены успешно")
        return
    verify_rebuild(tag, run_id, run["head_sha"], macos)
    return run["head_sha"]


def verify_rebuild(tag, run_id, commit, macos):
    require(type(macos) is int and macos > 0, "Нужен номер повторной сборки")
    jobs = api(f"actions/runs/{run_id}/jobs")["jobs"]
    for platform in ("linux-x64", "windows-x64"):
        matches = [job for job in jobs if f", {platform}," in job["name"]]
        require(len(matches) == 1 and matches[0]["conclusion"] == "success",
                f"Не завершена проверка {platform} по тегу")
    original = [job for job in jobs if ", macos-arm64," in job["name"]]
    require(len(original) == 1 and not original[0]["steps"] and
            (original[0]["status"] == "queued" or original[0]["conclusion"] == "cancelled"),
            "Замена допустима только если исходная проверка macOS не начиналась")
    retry = api(f"actions/runs/{macos}")
    require(retry["path"] == ".github/workflows/macos-rebuild.yml" and
            retry["event"] == "workflow_dispatch" and retry["head_branch"] == "main" and
            retry["display_title"] == f"macOS 26 · {tag} · {commit}" and
            retry["conclusion"] == "success", "Нужна успешная проверка macOS для того же тега и коммита")


def download(root, run, tag, macos, commit):
    repo = os.environ["GITHUB_REPOSITORY"]

    def fetch(number, name=None):
        output = root / name if name else root
        options = ["--name", name] if name else []
        subprocess.run(["gh", "run", "download", str(number), "--repo", repo, "--dir", str(output), *options],
                       check=True)

    if macos is None:
        fetch(run)
        return
    fetch(run, "pob2-v2-linux-x64")
    fetch(run, "pob2-v2-windows-x64")
    fetch(macos, "pob2-v2-macos-arm64")
    source = (root / "pob2-v2-macos-arm64/source.txt").read_text(encoding="utf-8").splitlines()
    marker = api(f"contents/tool/engine-release.txt?ref={commit}")
    engine_tag = base64.b64decode(marker["content"]).decode("ascii").strip()
    require(re.fullmatch(r"v[34567]\.\d+\.\d+", engine_tag), "Некорректный тег движка")
    pin = subprocess.check_output(
        ["gh", "api", f"repos/Hecatoncheir/pob2_engine/commits/{engine_tag}", "--jq", ".sha"], text=True).strip()
    require(source == [tag, commit, pin], "Исходники повторной сборки отличаются от тегов")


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


def stage(tag, run, release, macos=None):
    require(re.fullmatch(r"v[234567]\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)(?:-rc\.[1-9]\d*)?", tag), "Нужен тег выпуска или кандидата v2, v3, v4, v5 или v6")
    require(type(run) is int and type(release) is int, "Нужны номера запуска и черновика")
    commit = verify_run(tag, run, macos)
    draft(tag, release)
    repo = os.environ["GITHUB_REPOSITORY"]
    with tempfile.TemporaryDirectory() as tmp:
        download(Path(tmp), run, tag, macos, commit)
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
    alternate = os.environ.get("MACOS_RUN")
    stage(os.environ["RELEASE_TAG"], int(os.environ["BUILD_RUN"]), int(os.environ["DRAFT_ID"]),
          int(alternate) if alternate else None)
