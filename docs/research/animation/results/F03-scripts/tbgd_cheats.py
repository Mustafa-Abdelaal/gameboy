"""F03 M1: find Star Rail's camera-cheat steps in TurnBasedGameData ability files.
Usage: python3 -I tbgd_cheats.py <ConfigAbility/Avatar dir> <out.json>"""
import json, os, re, sys, collections
TYPES = ["ScaleCharacterModel","SetAttachmentScale","SetAttachmentVisibility","SetCharacterPartsVisibility",
 "SetEntityVisible","SetTeamRootOffset","SetTeamFormation","MoveStageOnTargetForward","SetEntityForbidCameraDither",
 "SetCharacterVisibleInViewMode","HideLevelStage","SyncCharLightAndCameraDir","SetEntityPosition","ShowEntityConfig",
 "AddGlobalDynamicOffsetIgnoreEntity","SetCharacterFormation","MoveTeam"]
src, out = sys.argv[1], sys.argv[2]
rows = []
def walk(node, ability, path):
    if isinstance(node, dict):
        ab = node.get("Name") if isinstance(node.get("Name"), str) and ("_Skill" in node.get("Name","") or "_Ability" in node.get("Name","") or "_PassiveSkill" in node.get("Name","")) else ability
        t = node.get("$type", "")
        short = t.replace("RPG.GameCore.", "")
        if short in TYPES:
            params = {k: v for k, v in node.items() if k not in ("$type",)}
            rows.append({"type": short, "ability": ab, "params": params})
        for k, v in node.items():
            walk(v, ab, path + [k])
    elif isinstance(node, list):
        for v in node: walk(v, ability, path)
for root, _, files in os.walk(src):
    for f in files:
        if not f.endswith("_Ability.json"): continue
        m = re.match(r"Avatar_(.+?)_00_Ability\.json", f)
        if not m: continue
        hero = m.group(1)
        if hero.startswith(("AetherDivide", "Mar_7th_10", "Test")): pass
        with open(os.path.join(root, f), encoding="utf-8") as fh:
            try: data = json.load(fh)
            except Exception as e: print("skip", f, e); continue
        before = len(rows)
        walk(data, None, [])
        for r in rows[before:]:
            r["hero"] = hero; r["file"] = os.path.relpath(os.path.join(root, f), src)
json.dump(rows, open(out, "w"), indent=1)
c = collections.Counter(r["type"] for r in rows)
heroes = collections.defaultdict(set)
for r in rows: heroes[r["type"]].add(r["hero"])
for t, n in c.most_common(): print(f"{t:38s} uses {n:4d}  heroes {len(heroes[t])}")
