#!/usr/bin/env python3
"""List Honkai: Star Rail monster MODELS (one row per prefab folder) from the public
TurnBasedGameData tables, so you can pick enemies to export. Research result 16.

Inputs are three JSON files from https://gitlab.com/Dimbreath/turnbasedgamedata
(ExcelOutput/MonsterTemplateConfig.json, ExcelOutput/MonsterConfig.json, TextMap/TextMapEN.json).
Optionally a folder with Config/ConfigAbility/Monster/*_Ability.json files adds the
attack states each monster uses (Skill01, Skill02, ...).

    python3 -I monster_candidates.py <template.json> <monster.json> <textmapEN.json> [--ability-dir DIR]
                                     [--grep REGEX] [--rank Minion|MinionLv2|Elite|LittleBoss|BigBoss]

Output: TSV on stdout: folder, rank, english name, template id, prefab path, attack states, intro.
The folder (for example W2_Beast01_00) is the name used in the game's own files:
prefab Characters/CharacterPrefabs/Monster/<folder>/Monster_<folder>.prefab.
The JSON is untrusted data: this script only reads it.
"""
import argparse, json, os, re, sys

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("template"); ap.add_argument("monster"); ap.add_argument("textmap")
    ap.add_argument("--ability-dir"); ap.add_argument("--grep"); ap.add_argument("--rank")
    a = ap.parse_args()
    tm = json.load(open(a.textmap, encoding="utf-8"))
    tpl = {t["MonsterTemplateID"]: t for t in json.load(open(a.template, encoding="utf-8"))}
    rows = {}
    for m in json.load(open(a.monster, encoding="utf-8")):
        t = tpl.get(m.get("MonsterTemplateID"))
        if not t or t.get("PrefabPath", "").count("/") < 4:
            continue
        folder = t["PrefabPath"].split("/")[3]
        name = tm.get(str(m.get("MonsterName", {}).get("Hash")), "")
        intro = tm.get(str(m.get("MonsterIntroduction", {}).get("Hash")), "")
        intro = re.sub(r"<[^>]+>", "", intro).replace("\\n", " ").replace("\n", " ").replace("\t", " ")
        old = rows.get(folder)
        if old is None or len(intro) > len(old[5]):  # keep the variant with the longest intro
            rows[folder] = [t.get("Rank", ""), name, str(t["MonsterTemplateID"]), t["PrefabPath"], "", intro]
    if a.ability_dir:
        for folder, r in rows.items():
            p = os.path.join(a.ability_dir, f"Monster_{folder}_Ability.json")
            if os.path.exists(p):
                s = open(p, encoding="utf-8").read()
                r[4] = " ".join(sorted(set(re.findall(r'"AnimStateName": "([A-Za-z0-9_]+)"', s))))
    pat = re.compile(a.grep, re.I) if a.grep else None
    print("folder\trank\tname\ttemplate_id\tprefab\tattack_states\tintro")
    for folder in sorted(rows):
        r = rows[folder]
        if a.rank and r[0] != a.rank:
            continue
        if pat and not (pat.search(r[1]) or pat.search(r[5]) or pat.search(folder)):
            continue
        print("\t".join([folder] + r))

if __name__ == "__main__":
    main()
