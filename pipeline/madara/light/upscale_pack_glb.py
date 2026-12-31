#!/usr/bin/env python3
"""The Zerneas pack's Madara is stored at one hundredth size (2 cm tall), so tools/anim/import_clip.gd cannot measure his legs.
Writes a copy of the .glb with that root scale taken away (only the scale of the top node changes; no clip moves that node).
    python3 -I pipeline/madara/light/upscale_pack_glb.py <mdlMadara_fire.glb> <out.glb>"""
import json
import struct
import sys

data = open(sys.argv[1], "rb").read()
size = struct.unpack("<I", data[12:16])[0]
gltf = json.loads(data[20:20 + size])
next(n for n in gltf["nodes"] if n.get("name") == "mdlMadara")["scale"] = [1.0, 1.0, 1.0]
text = json.dumps(gltf, separators=(",", ":")).encode()
text += b" " * (-len(text) % 4)
rest = data[20 + size:]
with open(sys.argv[2], "wb") as out:
    out.write(struct.pack("<4sII", b"glTF", 2, 20 + len(text) + len(rest)) + struct.pack("<I4s", len(text), b"JSON") + text + rest)
