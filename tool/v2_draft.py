"""Публикация комплектов PoB II и загрузка в черновик при ручном восстановлении."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile

from publish_release import api as github_api, asset_hashes, check_remote_tag
from release import ROOT, entry
from v2_version import NUMBER

FALLBACK = ("Скачайте установщик для своей системы или распакуйте переносной архив целиком. "
            "Движок и данные уже включены. Контрольные суммы SHA-256 приложены.")


def api(path, *flags, **kwargs):
    return github_api(f"repos/{os.environ['GITHUB_REPOSITORY']}/{path}", *flags, **kwargs)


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


def platform_builds(jobs, target):
    # Прежняя матрица и вложенная задача сборки каждой платформы.
    return [job for job in jobs if job["name"].startswith("desktop (")
            and f", {target}," in job["name"]
            and (" / " not in job["name"] or job["name"].endswith(" / build"))]


def verify_rebuild(tag, run_id, commit, macos):
    require(type(macos) is int and macos > 0, "Нужен номер повторной сборки")
    jobs = api(f"actions/runs/{run_id}/jobs")["jobs"]
    for platform in ("linux-x64", "windows-x64"):
        matches = platform_builds(jobs, platform)
        require(len(matches) == 1 and matches[0]["conclusion"] == "success",
                f"Не завершена проверка {platform} по тегу")
    original = platform_builds(jobs, "macos-arm64")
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
    require(re.fullmatch(rf"v{NUMBER}", engine_tag), "Некорректный тег движка")
    pin = subprocess.check_output(
        ["gh", "api", f"repos/Hecatoncheir/pob2_engine/commits/{engine_tag}", "--jq", ".sha"], text=True).strip()
    require(source == [tag, commit, pin], "Исходники повторной сборки отличаются от тегов")


def draft(tag, release_id):
    release = api(f"releases/{release_id}")
    require(release["tag_name"] == tag and release["draft"], "Ожидается черновик для выбранного тега")
    require(release["prerelease"] == ("-rc." in tag), "Статус черновика не соответствует тегу")
    return {f["name"]: f["digest"] for f in release["assets"]}


INSTALLERS = {"linux-x64": ".run", "windows-x64": "-setup.exe", "macos-arm64": ".dmg"}


def packages(number, platform):
    return (f"pob2-{number}-{platform}.tar.gz", f"pob2-ui-{number}-{platform}{INSTALLERS[platform]}")


def checksums(root, number, platforms=INSTALLERS):
    files = {}
    for platform in platforms:
        directory = root / f"pob2-v2-{platform}"
        for name in packages(number, platform):
            binary = directory / name
            manifest = directory / (name + ".sha256")
            require(binary.is_file() and manifest.is_file() and not binary.is_symlink() and not manifest.is_symlink(),
                    f"Отсутствует обычный файл пакета или контрольной суммы {name}")
            digest = sha256(binary)
            require(binary.stat().st_size and manifest.read_text(encoding="ascii").strip() == f"{digest}  {name}",
                    f"Не совпала контрольная сумма {name}")
            files[binary] = "sha256:" + digest
            files[manifest] = "sha256:" + sha256(manifest)
    return files


def sha256(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def stage(tag, run, release, macos=None):
    require(re.fullmatch(rf"v{NUMBER}(?:-rc\.[1-9][0-9]*)?", tag), "Нужен тег выпуска или кандидата PoB II")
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


def verified_public(release, names):
    actual = asset_hashes(release)
    require(not release["draft"] and not release["prerelease"] and actual.keys() == names,
            "Опубликован неполный или неожиданный набор файлов")
    require(all(actual.values()), "В выпуске есть незагруженные файлы")
    for asset in release["assets"]:
        name = asset["name"]
        if not name.endswith(".sha256"):
            continue
        data = subprocess.check_output([
            "gh", "api", f"repos/{os.environ['GITHUB_REPOSITORY']}/releases/assets/{asset['id']}",
            "-H", "Accept: application/octet-stream",
        ])
        binary = name.removesuffix(".sha256")
        require(actual[name] == "sha256:" + hashlib.sha256(data).hexdigest() and
                data.decode("ascii").strip() == f"{actual[binary].removeprefix('sha256:')}  {binary}",
                f"Контрольная сумма опубликованного файла не совпала: {binary}")


def upload_for_publish(release, tag, files):
    expected = {path.name: digest for path, digest in files.items()}
    actual = asset_hashes(release)
    require(release["draft"] and not release["prerelease"] and release["tag_name"] == tag,
            "Ожидается черновик стабильного выпуска для выбранного тега")
    require(actual.keys() <= expected.keys(), "В черновике есть неожиданные файлы")
    pending = [path for path, digest in files.items() if actual.get(path.name) != digest]
    if pending:
        subprocess.run(["gh", "release", "upload", tag, "--repo", os.environ["GITHUB_REPOSITORY"],
                        *pending, "--clobber"], check=True)
    require(draft(tag, release["id"]) == expected, "Состав черновика отличается от проверенных пакетов")
    return expected


def publish(tag, commit, root):
    require(re.fullmatch(rf"v{NUMBER}", tag), "Для публикации нужен стабильный тег PoB II")
    require(subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip() == commit,
            "Рабочая копия открыта на другом коммите")
    check_remote_tag(tag, commit)
    require(api(f"compare/{commit}...main?per_page=1")["status"] in {"ahead", "identical"},
            "Коммит тега должен входить в main")
    files = checksums(root, tag[1:])
    names = {path.name for path in files}
    pages = api("releases?per_page=100", "--paginate", "--slurp")
    matches = [item for page in pages for item in page if item["tag_name"] == tag]
    require(len(matches) <= 1, f"Для {tag} найдено несколько выпусков")
    release = matches[0] if matches else None
    if release and not release["draft"]:
        verified_public(release, names)
        print(release["html_url"])
        return
    changelog = ROOT / "CHANGELOG.md"
    text = changelog.read_text(encoding="utf-8-sig") if changelog.is_file() else ""
    metadata = {"name": f"PoB II {tag}", "body": entry(text, tag[1:]) or FALLBACK}
    if release is None:
        release = api("releases", method="POST",
                      body={**metadata, "tag_name": tag, "target_commitish": commit, "draft": True})
    expected = upload_for_publish(release, tag, files)
    check_remote_tag(tag, commit)
    result = api(f"releases/{release['id']}", method="PATCH",
                 body={**metadata, "draft": False, "make_latest": "true"})
    require(not result["draft"] and result["tag_name"] == tag and asset_hashes(result) == expected,
            "Опубликованный выпуск отличается от проверенного черновика")
    print(result["html_url"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--publish", type=Path)
    args = parser.parse_args()
    if args.publish:
        publish(os.environ["GITHUB_REF_NAME"], os.environ["GITHUB_SHA"], args.publish)
    else:
        alternate = os.environ.get("MACOS_RUN")
        stage(os.environ["RELEASE_TAG"], int(os.environ["BUILD_RUN"]), int(os.environ["DRAFT_ID"]),
              int(alternate) if alternate else None)
