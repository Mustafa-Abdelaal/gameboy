#!/usr/bin/env python3
"""Multiply the vertex positions of every mesh in a rigged .glb by a factor, in place.

For Honkai: Star Rail exports: after `tools/pipeline.sh convert` the skeleton is in metres (hips at 1.04) but the
mesh vertices are still in the FBX's centimetre-scaled units (the body is 0.018 tall). `inspect.json` shows it as
"height": 0.0182. The skeleton and its inverse bind matrices stay as they are. The root node's 0.01 scale is set back to 1.

    python3 -I tools/pipeline/rescale_mesh.py <model.glb> [factor=100]
"""
import os
import struct
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "anim"))
from unity_anim_to_glb import read_glb, write_glb  # noqa: E402

if len(sys.argv) < 2:
    print(__doc__)
    sys.exit(2)
path = sys.argv[1]
factor = float(sys.argv[2]) if len(sys.argv) > 2 else 100.0
js, binary = read_glb(path)
binary = bytearray(binary)
seen = set()
for mesh in js["meshes"]:
    for prim in mesh["primitives"]:
        ai = prim["attributes"]["POSITION"]
        if ai in seen:
            continue
        seen.add(ai)
        acc = js["accessors"][ai]
        bv = js["bufferViews"][acc["bufferView"]]
        stride = bv.get("byteStride", 12)
        base = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
        for i in range(acc["count"]):
            off = base + i * stride
            x, y, z = struct.unpack_from("<3f", binary, off)
            struct.pack_into("<3f", binary, off, x * factor, y * factor, z * factor)
        acc["min"] = [v * factor for v in acc["min"]]
        acc["max"] = [v * factor for v in acc["max"]]
# the skeleton's inverse bind matrices were built under that 0.01 root scale: only their 3x3 part is x100, the
# translation is already in metres. Divide the 3x3 only. (Dividing the translation too left every bone's bind
# position near zero, and the skin stretched into long thin limbs as soon as a bone moved: found on Welt 2026-12-13.)
for skin in js.get("skins", []):
    ai = skin.get("inverseBindMatrices")
    if ai is None:
        continue
    acc = js["accessors"][ai]
    bv = js["bufferViews"][acc["bufferView"]]
    base = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    for i in range(acc["count"]):
        m = list(struct.unpack_from("<16f", binary, base + i * 64))
        for k in (0, 1, 2, 4, 5, 6, 8, 9, 10):
            m[k] /= factor
        struct.pack_into("<16f", binary, base + i * 64, *m)
# the FBX importer also leaves the scene's root node at 0.01 (centimetres); the bones below it are already in metres
for ri in js["scenes"][js.get("scene", 0)]["nodes"]:
    sc = js["nodes"][ri].get("scale")
    if sc and abs(sc[0] - 1.0 / factor) < 1e-4:
        js["nodes"][ri]["scale"] = [1.0, 1.0, 1.0]
        print("root node %s: scale %g -> 1" % (js["nodes"][ri].get("name"), sc[0]))
write_glb(path, js, bytes(binary))
print("scaled %d position accessor(s) by %g in %s" % (len(seen), factor, path))
