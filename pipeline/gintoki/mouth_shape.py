#!/usr/bin/env python3
"""Gives Gintoki one stored face shape, Mouth_A01 (mouth open for speaking), made from his own mouth bones.
The pose is the group "mouth_talk" of face_bones.json. It is baked into assets/characters/gintoki/gintoki.glb; nothing else in the
file changes. Run again after tools/pipeline.sh rebuilds the model, then `tools/godot.sh import`.
    ~/.local/opt/blender-linux/5.3/python/bin/python3.13 pipeline/gintoki/mouth_shape.py
                                     (needs numpy; Blender's python has it)"""
import json, os, struct, sys
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "docs/research/faces/results/H06-scripts"))
import patch_glb
from glb import G

SHAPE, GROUP = "Mouth_A01", "mouth_talk"
path = os.path.join(ROOT, "assets/characters/gintoki/gintoki.glb")
g = G(path)
j = g.j
nodes = j["nodes"]
parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}


def local(n):
    if "matrix" in n:
        return np.array(n["matrix"], float).reshape(4, 4).T
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    m = np.eye(4)
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                          [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(n.get("scale", [1, 1, 1]))
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def world(pose):
    """Every node's world matrix; `pose` maps a node to (move, turn) on the world's axes, about the node's own point."""
    out = {}

    def of(i):
        if i not in out:
            m = (of(parent[i]) if i in parent else np.eye(4)) @ local(nodes[i])
            if i in pose:
                move, turn = pose[i]
                m = m.copy()
                m[:3, :3] = turn @ m[:3, :3]
                m[:3, 3] += move
            out[i] = m
        return out[i]

    for i in range(len(nodes)):
        of(i)
    return out


rest = world({})
by_name = {n.get("name"): i for i, n in enumerate(nodes)}
at = lambda name: rest[by_name[name]][:3, 3]
unit = lambda v: v / np.linalg.norm(v)
# His own axes: x to his left, y up, z forward (the axes face_bones.json is written on).
left = unit(at("EYE_up_02_L") - at("EYE_up_02_R"))
up = at("MOUTH_up_middle") - at("MOUTH_down_middle")
up = unit(up - left * (up @ left))
axes = np.column_stack([left, up, np.cross(left, up)])
if axes[:, 2] @ (at("MOUTH_up_middle") - at("CHIN")) < 0:
    sys.exit("mouth_shape: the face's forward axis came out backwards")


def rotation(degrees):
    out = np.eye(3)
    for axis, deg in zip(axes.T, degrees):
        a = np.radians(deg)
        k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
        out = (np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k) @ out
    return out


pose = {}
for key, v in json.load(open(os.path.join(ROOT, "pipeline/gintoki/face_bones.json")))["groups"][GROUP].items():
    move = np.array(v.get("move_mm", [0, 0, 0]), float) / 1000.0
    turn = np.array(v.get("turn", [0, 0, 0]), float)
    sides = [(key, move, turn)]
    if key.endswith("*"):
        sides = [(key[:-1] + "_L", move, turn), (key[:-1] + "_R", move * [-1, 1, 1], turn * [1, -1, -1])]
    for bone, m, t in sides:
        pose[by_name[bone]] = (axes @ m, rotation(t))
posed = world(pose)

recipes = []
done_meshes = set()
for node in nodes:
    if "mesh" not in node or "skin" not in node or node["mesh"] in done_meshes:
        continue
    done_meshes.add(node["mesh"])
    mesh, skin = j["meshes"][node["mesh"]], j["skins"][node["skin"]]
    bind = g.acc(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    change = np.array([(posed[n] - rest[n]) @ bind[k] for k, n in enumerate(skin["joints"])])
    attrs = mesh["primitives"][0]["attributes"]
    v = g.acc(attrs["POSITION"]).astype(float)
    hv = np.column_stack([v, np.ones(len(v))])
    d = np.zeros((len(v), 3))
    total = np.zeros(len(v))
    for s in ("0", "1"):
        if "JOINTS_" + s not in attrs:
            continue
        joints = g.acc(attrs["JOINTS_" + s]).astype(int)
        w = g.acc(attrs["WEIGHTS_" + s])
        w = w.astype(float) / (np.iinfo(w.dtype).max if w.dtype.kind == "u" else 1.0)
        total += w.sum(1)
        for c in range(4):
            d += w[:, c:c + 1] * np.einsum("nij,nj->ni", change[joints[:, c]], hv)[:, :3]
    d /= np.maximum(total, 1e-9)[:, None]
    if np.linalg.norm(d, axis=1).max() > 0.0002:
        recipes.append({"name": SHAPE, "mesh": mesh["name"], "method": "given", "move": d})
patch_glb.patch(path, recipes, path)
