#!/usr/bin/env python3
"""List what the HSR asset map holds for one or more monster folders (models, clips,
controllers, textures) and print the AnimeStudio commands to export them. Research result 16.
UNTESTED: written without the game files; check the first run by eye.

    python3 -I list_monster_assets.py <hsr_map.map> <hsr_scan.py> W2_Beast01_00 [SW_Minion01_02 ...] [--tsv out.tsv]

- <hsr_map.map>  AnimeStudio's MessagePack asset map (the hsr-export skill has its path).
- <hsr_scan.py>  the decoder from the hsr-export skill (~/.claude/skills/hsr-export/hsr_scan.py);
                 tools/hsr/build_asset_id_index.py uses it the same way.
- folder names come from monster_candidates.py (for example W2_Beast01_00).
Map entry layout as used in tools/hsr/build_asset_id_index.py: [name, container, source block, path id, class id].
A match is: container contains "/monster/<folder>/" or the name starts with "Monster_<folder>"
(case ignored). Output: one line per asset (class, name, block file, container), then per folder
the battle clips (names with "_Ani_" but not "_Adv_Ani_") and a suggested export command.
The map is untrusted data: this script only reads it.
"""
import argparse, collections, importlib.util, mmap, re, sys

CLASS = {1: "GameObject", 21: "Material", 28: "Texture2D", 43: "Mesh", 48: "Shader", 74: "AnimationClip",
         91: "AnimatorController", 95: "Animator", 137: "SkinnedMeshRenderer", 221: "AnimatorOverrideController"}

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("map"); ap.add_argument("scanner"); ap.add_argument("folders", nargs="+"); ap.add_argument("--tsv")
    a = ap.parse_args()
    spec = importlib.util.spec_from_file_location("hs", a.scanner); hs = importlib.util.module_from_spec(spec); spec.loader.exec_module(hs)
    f = open(a.map, "rb"); m = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ); dec = hs.make_decoder(m)
    o = 2; n = hs.U(">I", m, o + 1)[0]; o += 5
    keys = {fo: ("/monster/" + fo.lower() + "/", "monster_" + fo.lower()) for fo in a.folders}
    hits = collections.defaultdict(list)
    for _ in range(n):
        e, o = dec(o)
        name, cont, src, cls = str(e[0]), str(e[1] or ""), str(e[2]).replace("\\", "/").rsplit("/", 1)[-1], e[4]
        lc, ln = cont.lower(), name.lower()
        for fo, (kc, kn) in keys.items():
            if kc in lc or ln.startswith(kn):
                hits[fo].append((CLASS.get(cls, str(cls)), name, src, cont))
    out = open(a.tsv, "w") if a.tsv else None
    for fo in a.folders:
        rows = sorted(set(hits[fo]))
        print(f"== {fo}: {len(rows)} assets")
        for r in rows:
            print("  " + "\t".join(r))
            if out: out.write(fo + "\t" + "\t".join(r) + "\n")
        clips = sorted({r[1] for r in rows if r[0] == "AnimationClip" and "_Ani_" in r[1] and "_Adv_Ani_" not in r[1]})
        print(f"  battle clips ({len(clips)}): " + " ".join(clips))
        blocks = sorted({r[2] for r in rows if r[0] in ("GameObject", "Animator", "Mesh")})
        cblocks = sorted({r[2] for r in rows if r[0] == "AnimationClip" and r[1] in clips})
        print("  model blocks: " + " ".join(blocks))
        print("  clip blocks:  " + " ".join(cblocks))
        print("  suggested (per block, from the AnimeStudio folder):")
        print(f'    AnimeStudio.CLI.exe <Asb>\\<model block> <out>\\model --game SR --map_op Load --map_name hsr_map --map_type MessagePack '
              f'--types Animator Texture2D Shader:None --names "(?i)^monster_{fo}" --export_type Convert --group_assets None')
        print(f'    AnimeStudio.CLI.exe <Asb>\\<clip block> <out>\\anim --game SR --map_op Load --map_name hsr_map --map_type MessagePack '
              f'--types AnimationClip --names "^Monster_{fo}_Ani_" --export_type Convert --group_assets None')
    if out: out.close()

if __name__ == "__main__":
    main()
