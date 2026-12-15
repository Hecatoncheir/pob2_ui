"""Сборка комплекта v2 из локальных исходников и проверка его автономной работы."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "docs/audit-v2-2026-12-13"))
import check

BUNDLES = {
    "linux-x64": "linux/x64/release/bundle",
    "windows-x64": "windows/x64/runner/Release",
    "macos-arm64": "macos/Build/Products/Release/PoB II.app",
}
FILES = ["client-data.json", "client-art.zip", "ggg-tree.zip", "warbringer.webp"]


def require(condition, message):
    if not condition:
        raise ValueError(message)


def digest(path):
    value = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            value.update(chunk)
    return value.hexdigest()


def place(dest, src):
    if dest.is_symlink() or dest.is_file():
        dest.unlink()
    if sys.platform == "win32":
        shutil.copy2(src, dest)
    else:
        dest.symlink_to(os.path.relpath(src, dest.parent))


def assemble(engine, bundle, version):
    mac = sys.platform == "darwin"
    suffix = ".exe" if sys.platform == "win32" else ""
    folder = bundle / "Contents/MacOS" if mac else bundle
    assets = (folder / "../Frameworks/App.framework/Resources" if mac else folder / "data")
    assets = assets / "flutter_assets/assets/ggg"
    require(not (assets.parent / "item_art.json").exists(),
            "В сборке остался каталог изображений 1.x. Очистите кэш Flutter и пересоберите приложение.")
    for name in FILES:
        require(digest(assets / name) == digest(check.ASSETS / name), f"Данные сборки отличаются — {name}")
    binary = folder / ("pob2-engine" + suffix)
    flags = "-s -w -X github.com/Hecatoncheir/pob2_engine/internal/buildinfo.Version=" + version
    subprocess.run(["go", "build", "-trimpath", "-ldflags", flags, "-o", binary, "./cmd/pob2-engine"],
                   cwd=engine, env=dict(os.environ, CGO_ENABLED="0"), check=True)
    mcp = folder / ("pob2mcp" + suffix)
    place(mcp, binary)
    for name in FILES[:-1]:
        place(folder / name, assets / name)
    resources = bundle / "Contents/Resources" if mac else folder
    (resources / "pob2-engine.version").write_text(version + "\n", encoding="ascii")
    shutil.copy2(engine / "THIRD_PARTY_NOTICES.md", resources / "ENGINE_NOTICES.md")
    if mac:
        subprocess.run(["codesign", "--force", "--deep", "--sign", "-", bundle], check=True)
        subprocess.run(["codesign", "--verify", "--deep", "--strict", bundle], check=True)
    return binary, mcp


def pinned(name):
    source = (ROOT / "lib/domain/game_version.dart").read_text(encoding="utf-8")
    match = re.search(rf"static const {name} = '([^']+)';", source)
    require(match, f"Не указано поле {name} выпуска GGG")
    return match[1]


def verify_league(binary, root, env):
    def run(*args):
        return json.loads(subprocess.check_output([binary, "league", *args], cwd=root, env=env))
    snapshot = str(Path(root) / "league.json")
    version = run("snapshot", "--out", snapshot)
    require(version == run("version"), "Версия снимка отличается от версии движка")
    report = run("compare", "--from", snapshot)
    require(all(not group.get("entries") for group in report["changes"].values()),
            "Сравнение одного выпуска выявило изменения")
    history = run("compare", "--from", pinned("previousTree"))
    require(history["from"]["tree"] == pinned("previousTree"), "Архив не совпадает с версией дерева")
    require("gems" not in history["changes"], "В архиве отсутствуют таблицы камней")


def verify_league_plan(w, run, root):
    plan = {"schema": 1, "tree": pinned("tree"), "class": "Sorceress",
            "steps": [{"level": 1, "nodes": [54447], "keyNodes": [54447], "completed": True}]}
    payload = base64.b64encode(json.dumps(plan).encode()).decode()
    xml = (f'<PathOfBuilding2><Build className="Sorceress" level="1"/>'
           f'<Tree><Spec classId="7" nodes="54447" treeVersion="{pinned("tree")}"/></Tree>'
           f'<Skills><SkillSet id="1"/></Skills></PathOfBuilding2>\n<!-- PoB II progression: {payload} -->')
    path = Path(root) / "league-plan.xml"
    path.write_text(xml, encoding="utf-8")
    args = ["compare", "--from", "@first.json", "--file", str(path), "--summary"]
    report = run(*args)
    require(report.get("progressionSteps") == 1 and report.get("preview"), "Не проверен этап плана")
    require(w.call("league_review", **{"from": "first.json", "xml": xml}) == report,
            "Различается проверка плана в CLI и MCP")
    copy = Path(root) / "league-copy.xml"
    run(*args, "--out", str(copy), "--expect", report["preview"])
    encoded = copy.read_text(encoding="utf-8").split("PoB II progression: ")[1].split(" -->")[0]
    require(json.loads(base64.b64decode(encoded)) == plan, "Потерян этап прокачки")
    require(path.read_text(encoding="utf-8") == xml, "Изменился исходный план")


def verify_league_mcp(binary, mcp, root, env):
    def run(*args):
        return json.loads(subprocess.check_output([binary, "league", *args], cwd=root, env=env))
    endpoint = Path(root) / "mcp-editor" / "endpoint.json"
    with subprocess.Popen([mcp, "--endpoint", endpoint], encoding="utf-8", cwd=root, env=env,
                          stdin=subprocess.PIPE, stdout=subprocess.PIPE) as process:
        try:
            w = check.Workshop(process)
            version = w.call("league_version")
            require(version == run("version"), "Версии CLI и MCP различаются")
            coverage = run("coverage")
            require(coverage == w.call("league_coverage"), "Разное покрытие в CLI и MCP")
            require(coverage["tree"]["main"]["total"] > 0 and coverage["skills"] > 0 and
                    coverage["supports"] > 0 and coverage["items"] > 0, "Пустой каталог покрытия")
            print(json.dumps(coverage, ensure_ascii=False))
            require(w.call("league_snapshot", name="first.json") == version, "Не сохранён снимок MCP")
            verify_league_plan(w, run, root)
            run("snapshot", "--out", "@second.json")
            files = w.call("league_list")
            require(files == run("list") and len(files["files"]) == 2, "Архивы CLI и MCP различаются")
            pair = w.call("league_compare", **{"from": "first.json", "to": "second.json", "summary": True})
            require(pair["page"]["matched"] == 0, "Ложное изменение между одинаковыми снимками")
            tree = pinned("previousTree")
            page = w.call("league_compare", **{"from": tree, "to": "first.json", "category": "nodes", "limit": 2})
            expected = run("compare", "--from", tree, "--to", "@first.json", "--category", "nodes", "--limit", "2")
            require(page == expected and page["page"]["returned"] == 2, "Изменения узлов в CLI и MCP различаются")
        finally:
            process.stdin.close()


def verify_attack(w):
    hero = w.warrior(24)
    require(hero["clientBuild"] == pinned("client") and hero["dataLeague"] == pinned("league"),
            "Не совпала версия игровых данных")
    require(hero["snapshot"]["treeVersion"] == pinned("tree"), "Не совпало дерево GGG")
    w.report("equip_item", slot="Weapon 1", raw="Rarity: Normal\nWooden Club")
    gem = dict(id="Metadata/Items/Gems/SkillGemEarthshatter", level=10)
    r = w.report("add_skill_group", gems=[gem])
    require(r["snapshot"]["buildInfo"]["statSets"]["enabled"], "Заблокирован выбор удара")
    stats = r["stats"]
    require(stats["BaseManaCost"] == 21 and stats["BaseAttackCritChance"] == 5, "Разлом земли")
    require(stats["Accuracy"] == 180 and stats["EnemyEvasion"] == 193, "Рейтинги 24-го уровня")
    require(stats["HitChance"] == 95 and stats["CritChance"] == 4.75, "Подтверждение крита меткостью")
    # 6–10 при 86% дают 5–9. Обычный удар на 7 и крит на 14 проходят броню отдельно.
    guaranteed = 7 * 1.05 / 0.79
    expected = 7 * 1.0475 * 0.95 / 0.79
    require(abs(stats["HitDPS"] - expected) < 1e-8, "Удар с учётом меткости")
    regular, critical = 7 * 70 / (126 + 70), 14 * 140 / (126 + 140)
    part = (regular * 0.9525 + critical * 0.0475) * 0.95 / 0.79
    require(stats["EnemyArmour"] == 126 and abs(stats["SkillPartDPS"] - part) < 1e-8,
            "Урон выбранного удара после брони")
    fixed = w.report("set_config", values={"hitChance": 100})["stats"]
    require(abs(fixed["HitDPS"] - guaranteed) < 1e-8, "Гарантированное попадание")
    swapped = w.report("select_weapon_set", index=2)
    require("HitDPS" not in swapped["stats"], "Учтена булава из неактивного набора")


def verify_supports(w):
    w.warrior(90)
    spell = check.FROSTBOLT
    rapid = "Metadata/Items/Gems/SupportGemArcaneTempoTwo"
    martial = "Metadata/Items/Gems/SupportGemMartialTempo"
    options = w.call("gem_supports", gems=[spell], targetIndex=1)
    require(rapid in options["supportIds"] and martial not in options["supportIds"],
            "В списке поддержек чар неверно обработаны типы умений")
    preview = w.call("preview_support", gems=[spell], targetIndex=1, supportId=rapid)
    require(abs(preview["after"] - 78.96) < 1e-8, "Расчёт Быстрого сотворения II")
    gem = dict(id="Metadata/Items/Gems/SupportGemControlledDestruction", level=1)
    stats = w.report("add_skill_group", gems=[spell, gem])["stats"]
    # Морозный шар уровня 10. Диапазон 38–56 усиливается на 30%.
    expected = (49 + 73) / 2 / 0.8
    require(stats["CritChance"] == 0 and abs(stats["HitDPS"] - expected) < 1e-8,
            "Запрет критических попаданий")
    considered = dict(id="Metadata/Items/Gem/SupportGemConsideredCasting", level=1)
    costs = w.report("update_skill_group", groupId=1, gems=[spell, considered])["stats"]
    require(costs["BaseManaCost"] == 20 and costs["ManaCost"] == 23, "Множитель затрат маны")


def verify_bow(w):
    w.warrior(90)
    w.report("equip_item", slot="Weapon 1", raw="Rarity: Normal\nCrude Bow")
    arrow = dict(id="Metadata/Items/Gems/SkillGemLightningArrow", level=10)
    stats = w.report("add_skill_group", gems=[arrow])["stats"]
    require(stats["ConversionPct"] == 80 and stats["HitDPS"] > 0, "Стрела молнии")
    require(abs(stats["PhysicalAverage"] + stats["LightningAverage"] - stats["AverageDamage"]) < 1e-8,
            "Преобразованный урон учтён дважды")


def verify_character(w):
    before = w.call("export_xml")["xml"]
    hero = dict(level=90, **{"class": "Warbringer"},
                passives=dict(hashes=[3936], specialisations=dict(set1=[46325], set2=[38646])),
                equipment=[dict(inventoryId="Ring", baseType="Iron Ring", explicitMods=["+21 to Strength"])],
                skills=[dict(typeLine="Frostbolt", properties=[dict(name="Level", values=[["10", 0]])],
                             socketedItems=[dict(typeLine="Controlled Destruction")])])
    copy = w.call("import_character", character={"character": hero}, preview=True)
    require(not copy["skipped"] and copy["skills"] == 1 and copy["passives"] == 3, "Импорт GGG")
    require(w.call("export_xml")["xml"] == before, "Просмотр изменил открытую сборку")
    first = w.report("import_xml", xml=copy["xml"])["stats"]
    require(first["Str"] == 36 and first["tree.melee"] == 20 and first["CritChance"] == 0,
            "Пассивы, кольцо или поддержка потеряны")
    other = w.report("select_weapon_set", index=2)["stats"]
    require(other["tree.melee"] == 10, "Пассив первого набора применился ко второму")


def verify_workshop(w):
    pools = check.resources(w)
    require(pools["level1"]["Life"] == 58 and pools["level100"]["Life"] == 1246, "Здоровье Воина")
    gear = check.equipment(w)
    require(not gear["known"] and not gear["magic"] and "rejected" in gear, "Кольцо в слоте шлема")
    tree = check.tree(w)
    require(tree["disconnected"].get("tree.melee", 0) == 0, "Отсоединённая ветвь")
    require(tree["level1"]["points"][0] == 23 and tree["level1"]["warnings"], "Перерасход очков")
    modes = check.sets(w)
    require(modes["saved"] == modes["reopened"] == [1, 1, 1, 0], "Очки наборов")
    skill = check.skills(w)
    require(abs(skill["default"]["HitDPS"] - 65.8) < 1e-8 and skill["status"] == "partial", "Морозный шар")
    require(abs(skill["rapid"]["HitDPS"] - 60.536) < 1e-8, "Ускорение сотворения чар")
    verify_attack(w)
    verify_supports(w)
    verify_bow(w)
    verify_character(w)
    character = check.character(w)
    require(character["ascendancyId"] > 0 and 3936 in character["nodes"], "Импорт персонажа")
    require(w.call("catalog", kind="gems", query="[DNT", limit=1)["total"] == 0, "Служебные записи")


def verify(binary, mcp, version):
    env = {k: v for k, v in os.environ.items() if not k.startswith("POB2_")}
    with tempfile.TemporaryDirectory() as root:
        env.update(POB2_UI_HOME=root, PYTHONUTF8="1")
        for exe in (binary, mcp):
            output = subprocess.check_output([exe, "--version"], env=env, cwd=root)
            require(json.loads(output)["version"] == version, "Не совпала версия движка")
        verify_league(binary, root, env)
        verify_league_mcp(binary, mcp, root, env)
        subprocess.run([binary, "doctor"], cwd=root, env=env, check=True)
        with subprocess.Popen([binary, "workbench"], encoding="utf-8", cwd=root, env=env,
                              stdin=subprocess.PIPE, stdout=subprocess.PIPE) as process:
            verify_workshop(check.Workshop(process))
    print("Автономные проверки мастерской пройдены")


def archive(bundle, target, version, output):
    output.mkdir(parents=True, exist_ok=True)
    path = output / f"pob2-{version}-{target}.tar.gz"
    with tarfile.open(path, "w:gz") as tar:
        tar.add(bundle, arcname=bundle.name if target == "macos-arm64" else "pob2")
    checksum = digest(path)
    path.with_name(path.name + ".sha256").write_text(f"{checksum}  {path.name}\n", encoding="ascii")
    print(path, checksum)


def build_version():
    text = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")
    match = re.search(r"^version: ([234567]\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)(?:-(?:dev|rc)\.[1-9]\d*)?)\+\d+$", text, re.M)
    require(match, "Для комплекта нужна допустимая версия 2.x–6.x в pubspec.yaml")
    return match[1]


def engine_version(version, tag):
    if tag == "v" + version:
        return version
    base, _, patch = version.rpartition(".")
    match = re.fullmatch(r"v" + re.escape(base) + r"\.(0|[1-9]\d*)", tag)
    require(re.fullmatch(r"[234567]\.\d+", base) and match and patch.isdigit() and int(match[1]) < int(patch),
            "Нужен движок того же выпуска или предыдущего исправления в этой серии")
    return tag[1:]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=BUNDLES)
    parser.add_argument("engine", type=Path)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    version = build_version()
    bundle = ROOT / "build" / BUNDLES[args.target]
    tag = (ROOT / "tool/engine-release.txt").read_text(encoding="ascii").strip()
    engine = engine_version(version, tag)
    binary, mcp = assemble(args.engine.resolve(), bundle, engine)
    verify(binary, mcp, engine)
    if args.output:
        archive(bundle, args.target, version, args.output)
