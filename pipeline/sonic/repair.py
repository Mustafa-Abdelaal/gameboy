#!/usr/bin/env python3
"""Sonic's model repairs, run on the imported .glb by `tools/pipeline.sh import` and `add-skin` (manifest "repair").

The game this model was ripped from places his face pieces with its own face animation, so the files hold them unposed:
- The nose sits in front of the muzzle on its thin stem and reads as a long black rod. It is pushed back until the stem
  is inside the muzzle.
- There is one mouth mesh for each side of the face and both show. They are renamed MouthL / MouthR (the same in every
  look), so the manifest's model_fixes can hide one and keep it as a spare.
- The eyelids are unposed too (Super Sonic's look shut): their mesh is taken off.
Running it twice does nothing the second time. Usage: python3 pipeline/sonic/repair.py <file.glb> [...]
"""
import json
import struct
import sys

NOSE_PUSH = 0.45  # share of the nose's own length it moves back into the face
NOSE_PUSH_LOW = 0.75  # the low-poly Shadow looks: their rod is thinner and starts further out
# where the rod sits (x, y, z bounds) in a low-poly look whose nose has no bone of its own
NOSE_BOX = ((-0.012, 0.012), (0.677, 0.699), (0.130, 0.200))


def repair(path):
    data = open(path, "rb").read()
    jlen = struct.unpack("<I", data[12:16])[0]
    g = json.loads(data[20:20 + jlen])
    blob = bytearray(data[20 + jlen + 8:])
    pushed = bool(g["asset"].get("extras", {}).get("sonic_repair"))

    def rows(i, fmt):
        acc = g["accessors"][i]
        view = g["bufferViews"][acc["bufferView"]]
        size = struct.calcsize(fmt)
        start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        step = view.get("byteStride", size)
        return [(start + n * step, struct.unpack_from(fmt, blob, start + n * step)) for n in range(acc["count"])]

    done = set()
    noses = 0
    for node in g["nodes"]:
        name = node.get("name", "")
        if "mesh" not in node:
            continue
        side = next((s for s in ("MouthL", "MouthR", "Eyelids") if name.endswith(s)), None)
        if side:
            node["name"] = side
        if side == "Eyelids":
            node.pop("mesh")
            node.pop("skin", None)
        if pushed or side == "Eyelids":
            continue
        joints = [g["nodes"][j]["name"] for j in g["skins"][node["skin"]]["joints"]]
        every, nose = [], []
        for prim in g["meshes"][node["mesh"]]["primitives"]:
            att = prim["attributes"]
            pos = att["POSITION"]
            kind = g["accessors"][att["JOINTS_0"]]["componentType"]
            bones = rows(att["JOINTS_0"], "<4B" if kind == 5121 else "<4H")
            weights = rows(att["WEIGHTS_0"], "<4f")  # Godot and Blender write float weights
            for (where, xyz), (_, j), (_, w) in zip(rows(pos, "<3f"), bones, weights):
                every.append(xyz)
                boxed = name.endswith("Shadow") and all(lo <= c <= hi for c, (lo, hi) in zip(xyz, NOSE_BOX))
                if (boxed or "Nose" in joints[j[w.index(max(w))]]) and where not in done:
                    done.add(where)
                    nose.append((pos, where, list(xyz)))
        if nose:
            span = [max(v[2][a] for v in nose) - min(v[2][a] for v in nose) for a in range(3)]
            axis = span.index(max(span))
            forward = sum(v[2][axis] for v in nose) / len(nose) - sum(v[axis] for v in every) / len(every)
            share = NOSE_PUSH_LOW if name.endswith("Shadow") else NOSE_PUSH
            push = span[axis] * share * (1 if forward > 0 else -1)
            for pos, where, xyz in nose:
                xyz[axis] -= push
                struct.pack_into("<3f", blob, where, *xyz)
            for pos in {v[0] for v in nose}:
                acc = g["accessors"][pos]
                all_xyz = [r[1] for r in rows(pos, "<3f")]
                acc["min"] = [min(c) for c in zip(*all_xyz)]
                acc["max"] = [max(c) for c in zip(*all_xyz)]
            noses += 1
            print("repair: %s nose %d points back %.3f (axis %d)" % (name, len(nose), abs(push), axis))
    if noses:
        g["asset"].setdefault("extras", {})["sonic_repair"] = 1
    text = json.dumps(g, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(blob)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(blob), b"BIN\x00") + blob)


if __name__ == "__main__":
    for p in sys.argv[1:]:
        repair(p)
