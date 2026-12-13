#!/usr/bin/env python3
"""Propose a bone map (Godot humanoid bone name -> this skeleton's bone name) from bone names and the hierarchy.

    python3 tools/pipeline/propose_bonemap.py model.glb|model.gltf out.json

Writes the JSON (same format as tools/anim/bonemaps/ue_mannequin.json) with "checked": false.
It is a GUESS from name hints; a person must look at it, fix it, and set "checked": true.
Left/right is decided by the name only (_L, Left, .l ...); the pipeline's check_import and the sheets show if it is wrong.
Standard library only.
"""
import json
import os
import re
import struct
import sys

SPINE_HINTS = {
    "Hips": ["hips", "pelvis", "waist"],
    "Head": ["head"],
    "Neck": ["neck"],
}
# (humanoid name suffix without side, name hints in order of preference); {s} is replaced by the side markers
LIMB_HINTS = [
    ("Shoulder", ["clavicle", "collar", "shoulder"]),
    ("UpperArm", ["upperarm", "upper_arm", "uparm", "arm", "shoulder"]),
    ("LowerArm", ["lowerarm", "lower_arm", "forearm", "elbow"]),
    ("Hand", ["hand", "wrist"]),
    ("UpperLeg", ["upperleg", "upleg", "thigh", "upper_leg"]),
    ("LowerLeg", ["lowerleg", "calf", "shin", "knee", "clank", "leg"]),
    ("Foot", ["foot", "ankle", "toe1"]),
    ("Toes", ["toebase", "toes", "toe2", "ball", "toe"]),
]
FINGERS = {"Thumb": ["thumb"], "Index": ["index", "fore"], "Middle": ["middle"], "Ring": ["ring", "medicinal"],
           "Little": ["little", "pinky", "pinkie"]}


def load_gltf_nodes(path):
    with open(path, "rb") as f:
        head = f.read(4)
        if head == b"glTF":
            f.read(8)
            n, _ = struct.unpack("<II", f.read(8))
            g = json.loads(f.read(n))
        else:
            f.seek(0)
            g = json.load(f)
    return g


def side_of(name):
    n = name.lower()
    if re.search(r"(^|[_.\-\s])(l|left)([_.\-\s]|\d|$)", n) or n.startswith("left") or n.endswith("left"):
        return "Left"
    if re.search(r"(^|[_.\-\s])(r|right)([_.\-\s]|\d|$)", n) or n.startswith("right") or n.endswith("right"):
        return "Right"
    return ""


def propose(path):
    g = load_gltf_nodes(path)
    nodes = g["nodes"]
    joints = g["skins"][0]["joints"]
    names = [nodes[j]["name"] for j in joints]
    children = {nodes[j]["name"]: [nodes[c]["name"] for c in nodes[j].get("children", []) if c in set(joints)] for j in joints}
    parent = {c: p for p, cs in children.items() for c in cs}

    def depth_below(n):
        return 1 + max([depth_below(c) for c in children[n]] or [0])

    m = {}
    low = {n: n.lower() for n in names}
    for h, hints in SPINE_HINTS.items():
        for hint in hints:
            c = [n for n in names if low[n] == hint or low[n].endswith("_" + hint) or low[n].startswith(hint + "_")]
            c = [n for n in c if not side_of(n)]
            if c:
                m[h] = c[0]
                break
    # spine: walk down from Hips to Neck/Head along the child that leads to the head
    if "Hips" in m and ("Neck" in m or "Head" in m):
        end = m.get("Neck") or m["Head"]
        chain, cur = [], end
        while cur in parent and parent[cur] != m["Hips"]:
            cur = parent[cur]
            chain.append(cur)
        chain.reverse()
        if m.get("Neck") and m["Neck"] in chain:
            chain.remove(m["Neck"])
        for h, n in zip(["Spine", "Chest", "UpperChest"], chain[:3]):
            m[h] = n
    used = set(m.values())
    for side in ("Left", "Right"):
        mine = [n for n in names if side_of(n) == side and n not in used and not re.search(r"eye|brow|cheek|mouth|tooth|option", n.lower())]
        for part, hints in LIMB_HINTS:
            for hint in hints:
                c = [n for n in mine if hint in low[n] and not re.search(r"(roll|twist|_c$|helper|\d$)", low[n].replace(hint, ""))]
                if c and c[0] not in used:
                    m[side + part] = c[0]
                    used.add(c[0])
                    break
        for fname, hints in FINGERS.items():
            for hint in hints:
                chain_names = sorted(n for n in mine if hint in low[n] and re.search(r"\d", low[n]))
                if chain_names:
                    segs = ["Metacarpal", "Proximal", "Distal"] if fname == "Thumb" else ["Proximal", "Intermediate", "Distal"]
                    start = 0 if fname == "Thumb" else 1   # four-bone fingers: bone 0 is the hand-side base, skip it
                    for seg, n in zip(segs, chain_names[start:start + 3]):
                        m[side + fname + seg] = n
                    break
    return m


def main(argv):
    if len(argv) != 2:
        sys.exit(__doc__)
    m = propose(argv[0])
    out = {"name": os.path.basename(os.path.dirname(os.path.abspath(argv[1]))), "checked": False,
           "about": "PROPOSED by tools/pipeline/propose_bonemap.py from name hints. Check every line, fix, then set checked to true.",
           "map": m}
    with open(argv[1], "w") as f:
        json.dump(out, f, indent=1)
        f.write("\n")
    print("proposed %d bones -> %s (checked: false)" % (len(m), argv[1]))


if __name__ == "__main__":
    main(sys.argv[1:])
