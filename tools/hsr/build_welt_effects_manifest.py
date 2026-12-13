#!/usr/bin/env python3
"""Rebuild welt_effects_manifest.tsv: for every texture/mesh path listed in
docs/art/welt-effects-ingredients.md (full list at the end of that file), find in the AnimeStudio
asset map which block files hold it. Output: kind, asset name, container, block (one row per name per block).
Usage: python3 -I tools/hsr/build_welt_effects_manifest.py > tools/hsr/welt_effects_manifest.tsv
Takes about 2 minutes (reads the 2 GB map). Note: path ids repeat between blocks, so never index by path id."""
import importlib.util, mmap, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("hs", os.path.expanduser("~/.claude/skills/hsr-export/hsr_scan.py"))
hs = importlib.util.module_from_spec(spec); spec.loader.exec_module(hs)
MAP = "/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5/Maps/hsr_map.map"
doc = open(os.path.join(HERE, "../../docs/art/welt-effects-ingredients.md")).read().split("\n")
start = next(i for i, l in enumerate(doc) if l.startswith("### Full texture and mesh list"))
want = []; kind = None
for l in doc[start:]:
    if l.startswith("Textures"): kind = "tex"
    elif l.startswith("Meshes"): kind = "mesh"
    m = re.match(r"- (\S+) : `(.+)`", l)
    if m: want.append((kind, m.group(1), "assets/asbres/" + m.group(2)))
wantc = {w[2] for w in want}
f = open(MAP, "rb"); m = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ); dec = hs.make_decoder(m)
o = 2; n = hs.U(">I", m, o + 1)[0]; o += 5
found = {}
for i in range(n):
    e, o = dec(o)
    if e[1] in wantc and e[4] in (28, 43):
        found.setdefault((e[0], e[1]), set()).add(e[2].replace("\\", "/").rsplit("/", 1)[-1])
for k, name, cont in want:
    blocks = found.get((name, cont))
    if not blocks:
        print(f"MISSING {name} {cont}", file=sys.stderr); continue
    for b in sorted(blocks): print(f"{k}\t{name}\t{cont}\t{b}")
