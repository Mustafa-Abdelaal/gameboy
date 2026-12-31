#!/usr/bin/env python3
"""One scan of the whole Star Rail asset map for every monster: hsr_monster_scan.py <map> <out.json>
Stops quietly where a cut-off map ends. Prints the monsters whose model, textures and battle clips are all found."""
import collections, importlib.util, json, mmap, os, struct, sys

spec = importlib.util.spec_from_file_location("s", os.path.expanduser("~/.claude/skills/hsr-export/hsr_scan.py"))
hs = importlib.util.module_from_spec(spec)
spec.loader.exec_module(hs)
f = open(sys.argv[1], "rb")
m = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ)
dec = hs.make_decoder(m)
o = 3
n = struct.unpack_from(">I", m, o)[0]
o += 4
out = []
for i in range(n):
    try:
        e, o = dec(o)
    except (IndexError, ValueError, struct.error):
        print("map ends at entry", i, "of", n)
        break
    if e[1].startswith("assets/asbres/characters/monster/") or "/characters/monster/" in e[1]:
        out.append({"name": e[0], "container": e[1], "block": e[2].replace("\\", "/").rsplit("/", 1)[-1], "classId": e[4]})
json.dump({"entries": out}, open(sys.argv[2], "w"))
have = collections.defaultdict(lambda: collections.defaultdict(set))
for e in out:
    ch = e["container"].split("characters/monster/")[1].split("/")[0]
    c = e["container"]
    if e["classId"] == 95 and c.endswith("monster_%s_model.fbx" % ch):
        have[ch]["model"].add(1)
    if e["classId"] == 28 and "/texture/" in c:
        have[ch]["tex"].add(c.rsplit("/", 1)[-1])
    if e["classId"] == 74 and "_ani_" in c and "_adv_" not in c:
        have[ch]["anim"].add(c.rsplit("_ani_", 1)[-1].split(".")[0])
for ch in sorted(have):
    h = have[ch]
    a = h["anim"]
    color = any("body" in t and "color" in t for t in h["tex"])
    if h["model"] and color and {"standby", "die", "hit_hf"} <= a and any(x.startswith("skill") for x in a):
        print(ch, "tex=%d" % len(h["tex"]), "skills=" + ",".join(sorted(x for x in a if x.startswith("skill"))[:5]),
              "ramp" if any("ramp" in t for t in h["tex"]) else "NORAMP", "light" if any("lightmap" in t for t in h["tex"]) else "NOLIGHT")
