#!/usr/bin/env python3
"""Give a body that has no gun bones the gun bones of another Star Rail hero, and skin a gun model onto them.

    python3 -I tools/pipeline/graft_gun.py <body.glb> <donor model.glb with its skinned gun> <gun.glb>

Made for Train Heartnet: Caelus's body plays Boothill's clips, which move Boothill's revolver on its own bones.
The missing bones are copied (with their places) under the parents of the same name, and the gun model (Hades,
untextured, barrel along -X, up +Y) is laid where the donor's revolver sits on bone Gun_00_JNT.
Edits <body.glb> in place; refuses if it already has the gun. Rerun it after the body is converted again.
"""
import os
import struct
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "anim"))
from unity_anim_to_glb import read_glb, write_glb  # noqa: E402

MESH = "Body_Weapon"  # the donor's name, so the import tools treat it the same way
GUN_BONE = "Gun_00_JNT"
GUN_LENGTH = 0.37  # metres, muzzle to the end of the grip (art fit; the donor's revolver is 0.34)
GRIP_PART = 0.15  # the rearmost share of a gun's length: used to line the two grips up
COLOUR = [0.09, 0.09, 0.11, 1.0]  # the download has no picture: dark gun metal
FORMATS = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}
SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def reader(js, binary):
    def read(i):
        a = js["accessors"][i]
        v = js["bufferViews"][a["bufferView"]]
        fmt = "<%d%s" % (SIZES[a["type"]], FORMATS[a["componentType"]])
        step = v.get("byteStride", struct.calcsize(fmt))
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return [struct.unpack_from(fmt, binary, start + k * step) for k in range(a["count"])]
    return read


def matrix(node):
    """A node's own 4x4 (rows), for the gun file, whose nodes only use "matrix"."""
    m = node.get("matrix")
    if m is None:
        return [[float(r == c) for c in range(4)] for r in range(4)]
    return [[m[c * 4 + r] for c in range(4)] for r in range(4)]


def times(a, b):
    return [[sum(a[r][k] * b[k][c] for k in range(4)) for c in range(4)] for r in range(4)]


def gun_triangles(path):
    """(points, normals, indices) of the whole gun file in its own world space."""
    js, binary = read_glb(path)
    read = reader(js, binary)
    points, normals, index = [], [], []

    def walk(i, outer):
        node = js["nodes"][i]
        m = times(outer, matrix(node))
        if "mesh" in node:
            for prim in js["meshes"][node["mesh"]]["primitives"]:
                base = len(points)
                for v in read(prim["attributes"]["POSITION"]):
                    points.append([sum(m[r][c] * v[c] for c in range(3)) + m[r][3] for r in range(3)])
                for v in read(prim["attributes"]["NORMAL"]):
                    n = [sum(m[r][c] * v[c] for c in range(3)) for r in range(3)]
                    size = sum(x * x for x in n) ** 0.5 or 1.0
                    normals.append([x / size for x in n])
                index.extend(base + x[0] for x in read(prim["indices"]))
        for c in node.get("children", []):
            walk(c, m)

    for root in js["scenes"][js.get("scene", 0)]["nodes"]:
        walk(root, matrix({}))
    return points, normals, index


def donor_grip(js, binary):
    """The donor revolver's points on the gun bone, in that bone's own space (barrel -Y, up +Z)."""
    read = reader(js, binary)
    node = next(n for n in js["nodes"] if n.get("name") == MESH)
    skin = js["skins"][node["skin"]]
    names = [js["nodes"][j]["name"] for j in skin["joints"]]
    inverse = read(skin["inverseBindMatrices"])[names.index(GUN_BONE)]
    out = []
    for prim in js["meshes"][node["mesh"]]["primitives"]:
        for v, j, w in zip(*(read(prim["attributes"][k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0"))):
            if names[j[w.index(max(w))]] == GUN_BONE:
                out.append([inverse[r] * v[0] + inverse[4 + r] * v[1] + inverse[8 + r] * v[2] + inverse[12 + r] for r in range(3)])
    return out


def centre_of_rear(points):
    """The middle of the grip end: barrel along -Y, so the rear has the largest Y."""
    low, high = min(p[1] for p in points), max(p[1] for p in points)
    rear = [p for p in points if p[1] >= high - GRIP_PART * (high - low)]
    return [(min(p[k] for p in rear) + max(p[k] for p in rear)) / 2 for k in range(3)]


def main(body_path, donor_path, gun_path):
    js, binary = read_glb(body_path)
    if any(m.get("name") == MESH for m in js["meshes"]):
        raise SystemExit("%s already holds the gun" % body_path)
    donor, donor_bin = read_glb(donor_path)
    binary = bytearray(binary)
    by_name = {n.get("name"): i for i, n in enumerate(js["nodes"])}
    donor_parent = {c: i for i, n in enumerate(donor["nodes"]) for c in n.get("children", [])}
    added = []

    def graft(i):
        """The body's node for donor node i, copied (and its parents first) when the body has none of that name."""
        node = donor["nodes"][i]
        name = node["name"]
        if name not in by_name:
            parent = graft(donor_parent[i])
            js["nodes"].append({k: v for k, v in node.items() if k in ("name", "translation", "rotation", "scale")})
            by_name[name] = len(js["nodes"]) - 1
            js["nodes"][parent].setdefault("children", []).append(by_name[name])
            added.append(by_name[name])
        return by_name[name]

    for i, n in enumerate(donor["nodes"]):
        if any(word in n.get("name", "") for word in ("Gun", "Bolt")):
            graft(i)

    # the gun's points into the bone's space: its -X (barrel) to -Y, its +Y (up) to +Z
    points, normals, index = gun_triangles(gun_path)
    length = max(p[0] for p in points) - min(p[0] for p in points)
    scale = GUN_LENGTH / length
    points = [[p[2] * scale, p[0] * scale, p[1] * scale] for p in points]
    normals = [[n[2], n[0], n[1]] for n in normals]
    want, have = centre_of_rear(donor_grip(donor, donor_bin)), centre_of_rear(points)
    points = [[p[k] + want[k] - have[k] for k in range(3)] for p in points]

    def add(rows, kind, component, bounds=False):
        fmt = "<%d%s" % (SIZES[kind], FORMATS[component])
        binary.extend(b"\0" * (-len(binary) % 4))
        start = len(binary)
        for row in rows:
            binary.extend(struct.pack(fmt, *row))
        js["bufferViews"].append({"buffer": 0, "byteOffset": start, "byteLength": len(binary) - start})
        a = {"bufferView": len(js["bufferViews"]) - 1, "componentType": component, "count": len(rows), "type": kind}
        if bounds:
            a["min"] = [min(r[k] for r in rows) for k in range(SIZES[kind])]
            a["max"] = [max(r[k] for r in rows) for k in range(SIZES[kind])]
        js["accessors"].append(a)
        return len(js["accessors"]) - 1

    # every grafted bone is listed in this skin, so Godot makes all of them bones; only the gun bone has weight
    joints = added
    slot = joints.index(by_name[GUN_BONE])
    identity = [float(r == c) for r in range(4) for c in range(4)]
    js["materials"].append({"name": "Hades", "doubleSided": True, "pbrMetallicRoughness":
                            {"baseColorFactor": COLOUR, "metallicFactor": 0.4, "roughnessFactor": 0.45}})
    prim = {"attributes": {"POSITION": add(points, "VEC3", 5126, True), "NORMAL": add(normals, "VEC3", 5126),
                           "TEXCOORD_0": add([(0.0, 0.0)] * len(points), "VEC2", 5126),
                           "JOINTS_0": add([(slot, 0, 0, 0)] * len(points), "VEC4", 5123),
                           "WEIGHTS_0": add([(1.0, 0.0, 0.0, 0.0)] * len(points), "VEC4", 5126)},
            "indices": add([(x,) for x in index], "SCALAR", 5125), "material": len(js["materials"]) - 1}
    # the bind pose of the bones is where the file has them, but the gun's points are already in the bone's own space
    js["skins"].append({"joints": joints, "inverseBindMatrices": add([identity] * len(joints), "MAT4", 5126)})
    js["meshes"].append({"name": MESH, "primitives": [prim]})
    js["nodes"].append({"name": MESH, "mesh": len(js["meshes"]) - 1, "skin": len(js["skins"]) - 1})
    new = len(js["nodes"]) - 1
    body = next(i for i, n in enumerate(js["nodes"]) if "skin" in n)
    parent = next((n for n in js["nodes"] if body in n.get("children", [])), None)
    (parent["children"] if parent is not None else js["scenes"][js.get("scene", 0)]["nodes"]).append(new)
    js["buffers"][0]["byteLength"] = len(binary)
    write_glb(body_path, js, bytes(binary))
    print("%s <- %d gun bones, %s (%d points, %.2f m long)" % (body_path, len(added), MESH, len(points), GUN_LENGTH))


if __name__ == "__main__":
    if len(sys.argv) != 4:
        print(__doc__)
        sys.exit(2)
    main(*sys.argv[1:])
