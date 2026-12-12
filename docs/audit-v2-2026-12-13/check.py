"""Локальная диагностика v2. Открывает только новый процесс мастерской в памяти."""

import json
import os
from pathlib import Path
import subprocess
import sys

ASSETS = Path(__file__).resolve().parents[2] / "assets" / "ggg"
RING = "Item Class: Rings\nRarity: Magic\nIron Ring of the Bear\n--------\n+21 to Strength\n+14% to Cold Resistance"
FROSTBOLT = dict(id="Metadata/Items/Gems/SkillGemFrostbolt", level=10)
RAPID = dict(id="Metadata/Items/Gems/SupportGemArcaneTempo", level=1)


class Workshop:
    def __init__(self, process):
        self.process = process
        self.seq = 0
        self.request("initialize", dict(protocolVersion="2025-06-18", capabilities={},
                                        clientInfo=dict(name="v2-check", version="1")))
        self.request("notifications/initialized", {}, notify=True)

    def request(self, method, params, notify=False):
        self.seq += 1
        data = dict(jsonrpc="2.0", method=method, params=params)
        if not notify:
            data["id"] = self.seq
        print(json.dumps(data), file=self.process.stdin, flush=True)
        if notify:
            return
        for line in self.process.stdout:
            response = json.loads(line)
            if response.get("id") != self.seq:
                continue
            if "error" in response:
                raise RuntimeError(response["error"])
            return response["result"]
        raise RuntimeError("Движок завершился до ответа")

    def call(self, operation, **args):
        reply = self.request("tools/call", dict(name="pob_" + operation, arguments=args))
        if reply.get("isError"):
            raise ValueError(reply["content"][0]["text"])
        result = reply.get("structuredContent") or json.loads(reply["content"][0]["text"])
        return result.get("result", result)

    def report(self, operation, **args):
        return self.call(operation, **args)["report"]

    def warrior(self, level=22):
        return self.report("create_build", classId=6, level=level)


def stats(report):
    return {k: v for k, v in report["stats"].items() if v}


def resources(w):
    first, last = w.warrior(1), w.warrior(100)
    w.warrior()
    raw = ("Item Class: Rings\nRarity: Normal\nIron Ring\n--------\n"
           "+50 to maximum Life\n+10 to maximum Mana\n+12 to Spirit\n+95% to Fire Resistance")
    ring = w.report("equip_item", slot="Ring 1", raw=raw)
    return dict(level1=first["stats"], level100=last["stats"], ring=stats(ring))


def equipment(w):
    w.warrior()
    known = RING.replace("Iron Ring of the Bear", "Iron Ring")
    check = w.call("inspect_item", raw=known, slot="Helmet")
    magic = w.call("inspect_item", raw=RING, slot="Helmet")
    result = dict(known=check["compatible"], magic=magic["compatible"])
    try:
        helmet = w.report("equip_item", slot="Helmet", raw=RING)
        result.update(stats=stats(helmet), warnings=helmet["warnings"])
    except ValueError as error:
        result["rejected"] = str(error)
    return result


def tree(w):
    w.warrior()
    xml = w.call("export_xml")["xml"]
    edited = xml.replace('nodes="47175"', 'nodes="47175,46325"')
    if edited == xml:
        raise ValueError("Изменился формат дерева. Проверьте начальные узлы")
    result = dict(route=w.call("tree_hover", id=46325, compare=True)["tooltip"])
    try:
        r = w.report("import_xml", xml=edited)
        result.update(disconnected=stats(r), warnings=r["warnings"])
    except ValueError as error:
        result["rejected"] = str(error)
    w.warrior(1)
    try:
        r = w.report("tree_action", id=46565, action="allocate")
        result["level1"] = dict(points=r["pointCounts"], warnings=r["warnings"])
    except ValueError as error:
        result["level1"] = str(error)
    return result


def sets(w):
    w.warrior()
    w.call("tree_action", id=3936, action="allocate")
    for mode, target in [(1, 46325), (2, 38646)]:
        w.call("tree_options", mode=mode)
        saved = w.report("tree_action", id=target, action="allocate")
    reopened = w.report("import_xml", xml=w.call("export_xml")["xml"])
    second = w.report("select_weapon_set", index=2)
    return dict(saved=saved["pointCounts"], reopened=reopened["pointCounts"],
                set1=stats(reopened), set2=stats(second))


def skills(w):
    w.warrior()
    supports = w.call("gem_supports", gems=[FROSTBOLT])
    base = w.report("add_skill_group", gems=[FROSTBOLT])
    slow = w.report("set_config", values=dict(castSeconds=1))
    quality = w.report("update_skill_group", groupId=1, gems=[dict(FROSTBOLT, quality=20)])
    fast = w.report("update_skill_group", groupId=1, gems=[FROSTBOLT, RAPID])
    return dict(scope=supports.get("scope"), supportCount=len(supports["supportIds"]),
                default=stats(base), oneSecond=stats(slow), quality20=stats(quality),
                rapid=stats(fast), status=fast["status"])


def character(w):
    w.warrior()
    data = dict(level=22, **{"class": "Warrior"})
    r = w.report("import_character", character=dict(data, ascendancy="Warbringer"))
    result = dict(ascendancyId=r["ascendancyId"], warnings=r["warnings"])
    try:
        r = w.report("import_character", character=dict(data, passives=[3936], skills=[]))
        result["nodes"] = r["allocatedNodes"]
    except ValueError as error:
        result["error"] = str(error)
    return result


def main():
    if len(sys.argv) != 2:
        raise SystemExit("Укажите путь к исполняемому файлу pob2-engine v2")
    binary = Path(sys.argv[1]).resolve(strict=True)
    env = dict(os.environ, POB2_GAME_DATA=str(ASSETS / "client-data.json"),
               POB2_GAME_ART=str(ASSETS / "client-art.zip"))
    with subprocess.Popen([binary, "workbench"], env=env, encoding="utf-8", stdin=subprocess.PIPE,
                          stdout=subprocess.PIPE) as process:
        w = Workshop(process)
        results = {check.__name__: check(w) for check in
                   (resources, equipment, tree, sets, skills, character)}
        results["dnt"] = w.call("catalog", kind="gems", query="[DNT", limit=1)["total"]
        print(json.dumps(results, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
