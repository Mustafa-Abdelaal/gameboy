#!/usr/bin/env python3
"""Export one Star Rail ENEMY (monster) folder with AnimeStudio.CLI.

  python3 -I tools/pipeline/hsr_enemy_export.py <folder> [--out DIR] [--scan JSON]
  e.g.  hsr_enemy_export.py AML_Minion03_00

Writes <out>/{model,textures,anim}; default out is
/mnt/c/Users/Mustafa/Downloads/hsr/<folder lower case>. Only the battle clips (Ani_*, not Adv_Ani_*) are exported.
It uses the hsr-export skill's scanner (about 65 s the first time, then cached in
~/.cache/hsr-export/<folder>.json) to find which game block holds what: block names change
when the game updates, so never copy them from an old note. Run from WSL.
"""
import argparse, collections, json, os, re, subprocess, sys

SKILL = os.path.expanduser("~/.claude/skills/hsr-export")
ANIME = "/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5"
ASB_WIN = r"E:\Games\Star Rail\Games\StarRail_Data\StreamingAssets\Asb\Windows"

# After a game update the old map names blocks that are gone: build a new one (tools/pipeline/hsr_map_build.sh) and name it here.
MAP_NAME = os.environ.get("HSR_MAP_NAME", "hsr_map")

def wpath(p):
    return subprocess.check_output(["wslpath", "-w", p], text=True).strip()

def run(block, out, types, regex):
    cmd = [os.path.join(ANIME, "AnimeStudio.CLI.exe"), ASB_WIN + "\\" + block, wpath(out), "--game", "SR",
           "--map_op", "Load", "--map_name", MAP_NAME, "--map_type", "MessagePack",
           "--types", *types, "--containers", regex, "--export_type", "Convert", "--group_assets", "None"]
    r = subprocess.run(cmd, cwd=ANIME, capture_output=True, text=True)
    lines = [l for l in r.stdout.splitlines() if "Finished" in l or "Nothing" in l or "Exporting" in l]
    return lines[-1] if lines else r.stdout[-200:]

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("folder")
    ap.add_argument("--out", help="destination folder (default: Downloads/hsr/<folder lower case>)")
    ap.add_argument("--scan", help="scan json (default: ~/.cache/hsr-export/<folder>.json, made if missing)")
    a = ap.parse_args()
    ch = a.folder.lower()
    cache = a.scan or os.path.expanduser(f"~/.cache/hsr-export/{ch}.json")
    if not os.path.exists(cache):
        subprocess.check_call([sys.executable, "-I", os.path.join(SKILL, "hsr_scan.py"), ch, "--out", cache])
    entries = json.load(open(cache))["entries"]
    base = f"characters/monster/{ch}/"
    sel = collections.defaultdict(set)
    for e in entries:
        c = e["container"]
        if base not in c: continue
        if e["classId"] == 95 and c.endswith(f"/model/monster_{ch}_model.fbx"): sel[("model", e["block"])].add(c)
        if e["classId"] == 28: sel[("tex", e["block"])].add(c)
        # battle clips only: monster_<ch>_ani_*, never monster_<ch>_adv_ani_*
        if e["classId"] == 74 and f"/animation/monster_{ch}_ani_" in c: sel[("anim", e["block"])].add(c)
    root = a.out or os.path.join("/mnt/c/Users/Mustafa/Downloads/hsr", ch)
    for (kind, block), conts in sorted(sel.items()):
        out = os.path.join(root, {"model": "model", "tex": "textures", "anim": "anim"}[kind])
        os.makedirs(out, exist_ok=True)
        types = {"model": ["Animator"], "tex": ["Texture2D"], "anim": ["AnimationClip"]}[kind]
        rx = base + {"model": "model/", "tex": "texture/", "anim": f"animation/monster_{ch}_ani_"}[kind]
        print(f"{kind} <- {block[:8]} ({len(conts)}): {run(block, out, types, rx)}")
    print("done ->", root)

if __name__ == "__main__":
    main()
