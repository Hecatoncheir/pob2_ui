"""Публикация одной проверенной платформы без замены файлов остальных систем."""
import os
from pathlib import Path
import re
import subprocess
import tempfile

from publish_release import asset_hashes, check_remote_tag
from release import entry
from v2_draft import FALLBACK, INSTALLERS, NUMBER, api, checksums, packages, platform_builds, require, verified_public


def source(tag, run_id, target):
    require(re.fullmatch(rf"v{NUMBER}", tag), "Ожидается стабильная версия PoB II")
    require(target in INSTALLERS and run_id > 0, "Неизвестная платформа или номер запуска")
    run = api(f"actions/runs/{run_id}")
    require(run["event"] == "push" and run["path"] == ".github/workflows/v2.yml"
            and run["head_branch"] in (tag, "main"), "Ожидается сборка v2.yml из тега или main")
    commit = run["head_sha"]
    check_remote_tag(tag, commit)
    require(api(f"compare/{commit}...main?per_page=1")["status"] in {"ahead", "identical"},
            "Коммит выпуска должен входить в main")
    jobs = api(f"actions/runs/{run_id}/jobs?per_page=100")["jobs"]
    verify_platform(jobs, target)
    return commit


def verify_platform(jobs, target):
    matches = platform_builds(jobs, target)
    require(len(matches) == 1 and matches[0]["conclusion"] == "success",
            f"Нет успешной проверки {target} в этом запуске")


def release_notes(tag, commit):
    # Повторный запуск из main должен брать описание именно из тега.
    subprocess.run(["git", "fetch", "--no-tags", "--depth=1", "origin", f"refs/tags/{tag}"], check=True)
    file = f"{commit}:CHANGELOG.md"
    if not subprocess.check_output(["git", "ls-tree", commit, "--", "CHANGELOG.md"]):
        return FALLBACK
    text = subprocess.check_output(["git", "show", file]).decode("utf-8-sig")
    return entry(text, tag[1:]) or FALLBACK


def published_names(number):
    return {name + suffix for target in INSTALLERS for name in packages(number, target)
            for suffix in ("", ".sha256")}


def pending_files(release, files, number):
    require(not release["prerelease"], "Предварительный выпуск нельзя дополнить как стабильный")
    actual = asset_hashes(release)
    require(actual.keys() <= published_names(number), "В выпуске есть посторонние файлы")
    missing = []
    for path, digest in files.items():
        if path.name in actual:
            require(actual[path.name] == digest, f"Нельзя заменить опубликованный файл {path.name}")
        else:
            missing.append(path)
    return missing


def upload(release, tag, files):
    pending = pending_files(release, files, tag[1:])
    if not pending:
        return release
    require(not release.get("immutable"), "GitHub запретил добавлять файлы к этому выпуску")
    # Сначала архив и обе суммы, затем установщик, который видит автообновление.
    for path in sorted(pending, key=lambda p: p.name.startswith("pob2-ui-") and not p.name.endswith(".sha256")):
        subprocess.run(["gh", "release", "upload", tag, "--repo", os.environ["GITHUB_REPOSITORY"], path], check=True)
    current = api(f"releases/{release['id']}")
    require(not pending_files(current, files, tag[1:]), "Загружены не все файлы платформы")
    require(asset_hashes(release).items() <= asset_hashes(current).items(), "Изменились файлы другой платформы")
    return current


def versions(tag):
    return tuple(map(int, tag[1:].split(".")))


def find_release(tag, commit):
    pages = api("releases?per_page=100", "--paginate", "--slurp")
    history = [item for page in pages for item in page]
    matches = [item for item in history if item["tag_name"] == tag]
    require(len(matches) <= 1, "Несколько выпусков с одним тегом")
    if matches:
        return matches[0]
    body = {"name": f"PoB II {tag}", "tag_name": tag, "target_commitish": commit, "draft": True,
            "body": release_notes(tag, commit)}
    return api("releases", method="POST", body=body)


def publish(tag, commit, files):
    check_remote_tag(tag, commit)
    release = find_release(tag, commit)
    require(release["tag_name"] == tag, "Тег выпуска изменился")
    current = upload(release, tag, files)
    check_remote_tag(tag, commit)
    if current["draft"]:
        newer = newer_release_exists(tag)
        current = api(f"releases/{current['id']}", method="PATCH",
                      body={"draft": False, "make_latest": "false" if newer else "true"})
    require(current["tag_name"] == tag and not pending_files(current, files, tag[1:]),
            "Опубликованные файлы не совпадают с проверенным комплектом")
    # Незаконченная загрузка другой платформы не блокирует эту проверку.
    names = {path.name for path in files}
    assets = [asset for asset in current["assets"] if asset["name"] in names]
    verified_public({**current, "assets": assets}, names)
    print(current["html_url"])


def newer_release_exists(tag):
    pages = api("releases?per_page=100", "--paginate", "--slurp")
    return any(versions(item["tag_name"]) > versions(tag) for page in pages for item in page
               if not item["draft"] and not item["prerelease"] and re.fullmatch(rf"v{NUMBER}", item["tag_name"]))


def main():
    tag, target = os.environ["TAG"], os.environ["TARGET"]
    run_id = int(os.environ["SOURCE_RUN"])
    commit = source(tag, run_id, target)
    name = f"pob2-v2-{target}"
    with tempfile.TemporaryDirectory() as work:
        root = Path(work)
        subprocess.run(["gh", "run", "download", str(run_id), "--repo", os.environ["GITHUB_REPOSITORY"],
                        "--name", name, "--dir", root / name], check=True)
        files = checksums(root, tag[1:], [target])
        publish(tag, commit, files)


if __name__ == "__main__":
    main()
