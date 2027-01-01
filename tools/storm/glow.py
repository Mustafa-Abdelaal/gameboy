#!/usr/bin/env python3
"""Gives a chakra-mode body its glow in the toon file (docs/pipeline/storm-import.md, "A chakra-mode body").

    python3 tools/storm/glow.py <id> <body hex> <hair hex> [<piece>=<texture name> ...]
    python3 tools/storm/glow.py minato_edo FF9800 FFBE00 jacket=minato_edo_coat

Run after chakra.py baked the textures into assets/characters/<id>/toon/ and after the pipeline wrote the toon file.
A piece whose name contains <piece> uses <texture name>_chakra_base.png (a second chakra.py run, for a coat with its
own texture); hair uses _chakra_hair.png; every other surface except the eyes uses <id>_chakra_base.png. Safe to run again.
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(ROOT)
hero, body, hair = sys.argv[1:4]
other = dict(a.split("=") for a in sys.argv[4:])
path = "content/presentation/toon/%s_toon.tres" % hero
s = open(path, encoding="utf-8").read()
textures = {}


def texture(name):
    if not os.path.exists("assets/characters/%s/toon/%s.png" % (hero, name)):
        sys.exit("glow: no assets/characters/%s/toon/%s.png; bake it with chakra.py first" % (hero, name))
    return textures.setdefault(name, "g_" + name)


def put(block, field, value):
    line = "%s = %s" % (field, value)
    if re.search(r"^%s = " % field, block, re.M):
        return re.sub(r"^%s = .*$" % field, line, block, flags=re.M)
    return block.rstrip("\n") + "\n" + line + "\n\n"


def surface(m):
    block = m[0]
    name = re.search(r'^mesh_name = "(.*)"', block, re.M)
    if not name or name[1].startswith("eye"):
        return block
    is_hair, is_face = name[1].startswith("kami"), name[1].startswith("kao")
    base = next((t for piece, t in other.items() if piece in name[1]), hero)
    colour = hair if is_hair else body
    look = {"base": 'ExtResource("%s")' % texture(base + ("_chakra_hair" if is_hair else "_chakra_base")),
            "ramp_warm": 'ExtResource("%s")' % texture(hero + "_chakra_warm"),
            "ramp_cool": 'ExtResource("%s")' % texture(hero + "_chakra_cool"),
            "rim_strength": "0.7" if is_hair else "0.4" if is_face else "1",
            "glow_key": "Color(%s, 1)" % ", ".join("%.3g" % (int(colour[i:i + 2], 16) / 255) for i in (0, 2, 4)),
            "glow_key_range": "0.3", "glow_key_strength": "0.1" if is_face else "0.2"}
    for field, value in look.items():
        block = put(block, field, value)
    return block


s = re.sub(r'^\[sub_resource [^\n]*\n(?:[^\[\n][^\n]*\n)+\n?', surface, s, flags=re.M)
for name, tid in textures.items():
    if 'id="%s"' % tid not in s:
        s = s.replace("\n[sub_resource", '[ext_resource type="Texture2D" path="res://assets/characters/%s/toon/%s.png" id="%s"]\n\n[sub_resource'
                      % (hero, name, tid), 1)
open(path, "w", encoding="utf-8").write(s)
print("glow:", path, sorted(textures))
