#!/usr/bin/env python3
"""Pack a .gltf (JSON + external .bin and image files) into ONE self-contained .glb. Standard library only.

    python3 tools/pipeline/to_glb.py in.gltf out.glb [--drop NodeName ...] [--turn-y DEGREES]

Nothing is re-exported: bones, skin weights and textures are copied byte for byte, so the model is exactly
what the file said. Options:
  --drop NAME     remove the node(s) with this name (and everything below them) from the scene
                  (stray junk such as a floating helper mesh). Skinned bones are never dropped.
  --turn-y DEG    turn the whole character around the up axis (the skeleton's root bone), e.g. 180
                  when the model faces away from the camera in Godot (Godot's front is +Z).
"""
import base64
import json
import math
import os
import struct
import sys
import urllib.parse

MIME = {".png": "image/png", ".jpg": "image/jpeg", ".jpeg": "image/jpeg"}


def qmul(a, b):  # quaternions as (x, y, z, w)
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return [aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz]


def read_uri(base_dir, uri):
    if uri.startswith("data:"):
        return base64.b64decode(uri.split(",", 1)[1])
    with open(os.path.join(base_dir, urllib.parse.unquote(uri)), "rb") as f:
        return f.read()


def convert(src, dst, drop=(), turn_y=0.0):
    base = os.path.dirname(os.path.abspath(src))
    with open(src) as f:
        g = json.load(f)
    nodes = g["nodes"]
    joints = set(j for s in g.get("skins", []) for j in s["joints"])
    parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}

    dropped = []
    for i, n in enumerate(nodes):
        if n.get("name") in drop and i not in joints and i in parent:
            nodes[parent[i]]["children"].remove(i)
            dropped.append(n["name"])
    for sc in g.get("scenes", []):
        sc["nodes"] = [i for i in sc["nodes"] if nodes[i].get("name") not in drop or i in joints]

    if turn_y:
        h = math.radians(turn_y) / 2
        turn = [0.0, math.sin(h), 0.0, math.cos(h)]
        roots = [j for j in joints if parent.get(j) not in joints]
        for r in roots:
            n = nodes[r]
            n["rotation"] = qmul(turn, n.get("rotation", [0, 0, 0, 1]))
            if "translation" in n:  # keep the root where it was: turn its position around the up axis too
                x, y, z = n["translation"]
                c, s = math.cos(math.radians(turn_y)), math.sin(math.radians(turn_y))
                n["translation"] = [x * c + z * s, y, -x * s + z * c]

    # one binary chunk: the original buffer(s), then every image
    chunks = []
    offsets = []
    total = 0
    for b in g.get("buffers", []):
        data = read_uri(base, b["uri"]) if "uri" in b else b""
        offsets.append(total)
        chunks.append(data)
        total += len(data)
        pad = (-total) % 4
        chunks.append(b"\0" * pad)
        total += pad
    for bv in g.get("bufferViews", []):
        bv["byteOffset"] = bv.get("byteOffset", 0) + offsets[bv["buffer"]]
        bv["buffer"] = 0
    for img in g.get("images", []):
        if "uri" in img:
            data = read_uri(base, img.pop("uri"))
            ext = os.path.splitext(img.get("name", "x.png"))[1].lower()
            img["mimeType"] = img.get("mimeType") or ("image/jpeg" if data[:2] == b"\xff\xd8" else "image/png")
            g.setdefault("bufferViews", []).append({"buffer": 0, "byteOffset": total, "byteLength": len(data)})
            img["bufferView"] = len(g["bufferViews"]) - 1
            chunks.append(data)
            total += len(data)
            pad = (-total) % 4
            chunks.append(b"\0" * pad)
            total += pad
    g["buffers"] = [{"byteLength": total}]
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * ((-len(js)) % 4)
    binary = b"".join(chunks)
    out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(binary))
    out += struct.pack("<II", len(js), 0x4E4F534A) + js
    out += struct.pack("<II", len(binary), 0x004E4942) + binary
    os.makedirs(os.path.dirname(os.path.abspath(dst)), exist_ok=True)
    with open(dst, "wb") as f:
        f.write(out)
    return {"dropped": dropped, "images": len(g.get("images", [])), "bytes": len(out)}


def main(argv):
    if len(argv) < 2:
        sys.exit(__doc__)
    drop, turn, i = [], 0.0, 2
    while i < len(argv):
        if argv[i] == "--drop":
            drop.append(argv[i + 1]); i += 2
        elif argv[i] == "--turn-y":
            turn = float(argv[i + 1]); i += 2
        else:
            sys.exit(__doc__)
    r = convert(argv[0], argv[1], drop, turn)
    print("wrote %s (%d bytes, %d images packed, dropped: %s)" % (argv[1], r["bytes"], r["images"], r["dropped"] or "nothing"))


if __name__ == "__main__":
    main(sys.argv[1:])
