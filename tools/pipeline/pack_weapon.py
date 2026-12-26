#!/usr/bin/env python3
"""Cuts held weapons out of a character pack's .glb and turns each into a weapon of its own.

A pack models its weapons where the hands of the resting body are. This puts every named mesh with its grip at (0, 0, 0),
its tip up (+Y) and its cutting edge to +Z, and writes `<out>.glb` files that share one picture beside them.

Run (from the repo root; needs numpy, and pillow for --picture):
    uv run --offline --with numpy --with pillow python tools/pipeline/pack_weapon.py <pack.glb> <out folder> <picture name.png> \\
        [--picture=<the pack's picture when it is not inside the .glb>] "<mesh node>[/low|/high]=<out name>:<grip>" ...
<grip> = metres from the weapon's far low end to the middle of the grip. /low and /high: two weapons lie side by side in one
mesh; take the one at the lower or the higher x. Which end is the tip and which side cuts is measured: the guard is the widest
part and sits near the grip, and the point of a curved blade leans away from the cutting edge.
The twin blades of Shirou and Archer (Archer's own pair, cut out of his model by tools/blender/weapon_extract.py):
    ... pipeline/archer/work/blades/w1.glb assets/weapons/twin_blades twin_blades_color.png \\
        --picture=inbox/archer/hsr_export/avatar_00/textures/Avatar_Archer_00_Weapon.png "Weapon1/low=kanshou:0.1" "Weapon1/high=bakuya:0.1"
"""
import json
import os
import struct
import sys

import numpy as np

TYPES = {5126: "<f4", 5123: "<u2", 5125: "<u4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}


def read_glb(path):
    data = open(path, "rb").read()
    size = struct.unpack_from("<I", data, 12)[0]
    return json.loads(data[20:20 + size]), data[28 + size:]


def numbers(doc, blob, index):
    acc = doc["accessors"][index]
    view = doc["bufferViews"][acc["bufferView"]]
    width = WIDTH[acc["type"]]
    return np.frombuffer(blob, TYPES[acc["componentType"]], acc["count"] * width, view.get("byteOffset", 0) + acc.get("byteOffset", 0)).reshape(-1, width)


def turned(points, grip):
    """(the turn, the grip): rows of the turn are the pack's directions of the weapon's own x, y (tip) and z (edge)."""
    middle = points.mean(0)
    _, _, axes = np.linalg.svd(points - middle)
    tip, side = axes[0], axes[1]
    along, across = (points - middle) @ tip, (points - middle) @ side
    wide = [(np.ptp(across[np.abs(along - at) < 0.02]), at) for at in along]
    if max(wide)[1] > (along.min() + along.max()) / 2:  # the guard is near the high end: that is the grip's
        tip, along = -tip, -along
    if across[along.argmax()] > (across.min() + across.max()) / 2:
        side = -side
    turn = np.array([np.cross(tip, side), tip, side])
    local = (points - middle) @ turn.T
    low = local[:, 1].min()
    near = local[np.abs(local[:, 1] - low - grip) < 0.05]
    at = np.array([(near[:, 0].min() + near[:, 0].max()) / 2, low + grip, (near[:, 2].min() + near[:, 2].max()) / 2])
    return turn, middle + at @ turn


def write_glb(path, name, arrays, picture):
    blob, views, accs = b"", [], []
    for kind, data, target in arrays:
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        acc = {"bufferView": len(views) - 1, "componentType": 5126 if data.dtype.kind == "f" else 5123, "count": len(data), "type": kind}
        if kind == "VEC3":
            acc.update(min=[float(v) for v in data.min(0)], max=[float(v) for v in data.max(0)])
        accs.append(acc)
        blob += raw + b"\0" * (-len(raw) % 4)
    doc = {"asset": {"version": "2.0", "generator": "pack_weapon.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": name, "mesh": 0}],
           "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3, "material": 0}]}],
           "materials": [{"name": name, "doubleSided": True, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 0.6}}],
           "textures": [{"source": 0}], "images": [{"uri": picture}], "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(doc).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as out:
        out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                  + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def main(args):
    outside = [a.split("=", 1)[1] for a in args if a.startswith("--picture=")]
    args = [a for a in args if not a.startswith("--picture=")]
    if len(args) < 4:
        sys.exit(__doc__)
    pack, folder, picture = args[:3]
    doc, blob = read_glb(pack)
    os.makedirs(folder, exist_ok=True)
    if outside:
        from PIL import Image
        Image.open(outside[0]).convert("RGB").save(os.path.join(folder, picture), optimize=True)
    else:
        view = doc["bufferViews"][doc["images"][0]["bufferView"]]
        with open(os.path.join(folder, picture), "wb") as out:
            out.write(blob[view.get("byteOffset", 0):view.get("byteOffset", 0) + view["byteLength"]])
    for job in args[3:]:
        node_name, rest = job.split("=")
        node_name, _, half = node_name.partition("/")
        name, grip = rest.split(":")
        node = next((n for n in doc["nodes"] if n.get("name") == node_name), None)
        if node is None:
            sys.exit("ERROR: no mesh %s (have: %s)" % (node_name, ", ".join(n.get("name", "?") for n in doc["nodes"])))
        prim = doc["meshes"][node["mesh"]]["primitives"][0]
        points, normals, uvs = (numbers(doc, blob, prim["attributes"][k]).astype(np.float64) for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
        faces = numbers(doc, blob, prim["indices"]).ravel().astype(np.int64)
        if half:
            high = points[:, 0] > (points[:, 0].min() + points[:, 0].max()) / 2
            mine = high if half == "high" else ~high
            faces = faces.reshape(-1, 3)
            faces = (np.cumsum(mine) - 1)[faces[mine[faces].all(1)]].ravel()
            points, normals, uvs = points[mine], normals[mine], uvs[mine]
        turn, at = turned(points, float(grip))
        placed = (points - at) @ turn.T
        write_glb(os.path.join(folder, name + ".glb"), name, [
            ("VEC3", placed.astype("<f4"), 34962), ("VEC3", (normals @ turn.T).astype("<f4"), 34962), ("VEC2", uvs.astype("<f4"), 34962),
            ("SCALAR", faces.astype("<u2"), 34963)], picture)
        tip = placed[placed[:, 1].argmax()]
        print("PACK_WEAPON %s size %s tip %s" % (name, (placed.max(0) - placed.min(0)).round(3).tolist(), tip.round(3).tolist()))


if __name__ == "__main__":
    main(sys.argv[1:])
