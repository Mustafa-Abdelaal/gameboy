#!/usr/bin/env python3
"""Give parts of one mesh their own colour picture, in place.

  python3 -I tools/pipeline/split_body.py <model.glb> <textures folder> <Mesh> <first triangle>:<File.png> [...]

Some Star Rail monster exports lose the game's material slots: the FBX has one mesh and one UV set, but several
body textures. The slots survive as runs of triangles in their original order, so each run (from its first
triangle to the next one's) gets its own material. The starts are written in enemy_table.json ("body_split");
they were found by matching the UV edges to the painted edges of each texture.
"""
import os
import struct
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "anim"))
from unity_anim_to_glb import read_glb, write_glb  # noqa: E402


def main():
    glb, folder, mesh_name, *runs = sys.argv[1:]
    starts = [(int(r.split(":", 1)[0]), r.split(":", 1)[1]) for r in runs]
    js, binary = read_glb(glb)
    binary = bytearray(binary)
    mesh = next(m for m in js["meshes"] if m.get("name") == mesh_name)
    if len(mesh["primitives"]) != 1:
        sys.exit("%s is already split" % mesh_name)
    prim = mesh["primitives"][0]
    index = js["accessors"][prim["indices"]]
    total = index["count"] // 3
    size = {5121: 1, 5123: 2, 5125: 4}[index["componentType"]]
    mesh["primitives"] = []
    for i, (first, name) in enumerate(starts):
        end = starts[i + 1][0] if i + 1 < len(starts) else total
        part = dict(index, byteOffset=index.get("byteOffset", 0) + first * 3 * size, count=(end - first) * 3)
        part.pop("min", None)
        part.pop("max", None)
        js["accessors"].append(part)
        with open(os.path.join(folder, name), "rb") as f:
            data = f.read()
        binary += b"\0" * (-len(binary) % 4)
        js["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(data)})
        binary += data
        stem = os.path.splitext(name)[0]
        js.setdefault("images", []).append({"bufferView": len(js["bufferViews"]) - 1, "mimeType": "image/png", "name": name})
        js.setdefault("textures", []).append({"source": len(js["images"]) - 1})
        js["materials"].append({"name": stem, "doubleSided": True, "alphaMode": "OPAQUE",
                                "pbrMetallicRoughness": {"baseColorTexture": {"index": len(js["textures"]) - 1},
                                                         "metallicFactor": 0.0, "roughnessFactor": 1.0}})
        mesh["primitives"].append(dict(prim, indices=len(js["accessors"]) - 1, material=len(js["materials"]) - 1))
        print("%s triangles %d-%d <- %s" % (mesh_name, first, end - 1, name))
    js["buffers"] = [{"byteLength": len(binary)}]
    write_glb(glb, js, bytes(binary))


if __name__ == "__main__":
    main()
