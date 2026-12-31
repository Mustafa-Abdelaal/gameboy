#!/usr/bin/env python3
"""Give a rigged .glb that has UV maps but no materials its colour textures, in place.

Made for Honkai: Star Rail exports (the hsr-export skill): the FBX has no embedded pictures, the PNGs come in a
separate textures/ folder named Avatar_<Name>_<NN>_<Part>_Color.png.

    python3 -I tools/pipeline/apply_textures.py <model.glb> <textures folder> [--map Mesh=File.png ...] [--hide Mesh ...] [--check]

By default a mesh gets the *_Color.png whose part name starts like the mesh name (Body -> Body1, Face and
Face_Mask -> Face, Hair -> Hair; a mesh named like a part wins; Body1 / Body2 fall back to the plain Body part,
so Body_Color_L.png works). Use --map for anything else. --hide drops a mesh (a prop such as Idleshow or Phone) from
the model. --check changes nothing and prints one JSON line {"assigned": {mesh: file}, "unmatched": [...],
"hidden": [...], "already": [...]} (used by tools/pipeline/hsr.py to ask a question before it writes). Only the colour pictures are used; the toon
ramps and light maps of the game's shaders do not carry over. The alpha channel of those PNGs is a shader mask,
so the material ignores it (alphaMode OPAQUE). Meshes that already have a material are left alone.
"""
import glob
import json
import os
import re
import struct
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "anim"))
from unity_anim_to_glb import read_glb, write_glb  # noqa: E402


def color_parts(folder):
    """part name -> path of its colour picture: Body -> .../Avatar_X_00_Body_Color_L.png (plain *_Color.png first)."""
    colors = {}
    for p in sorted(glob.glob(os.path.join(folder, "*_Color*.png")), key=len):
        # monsters: Body_Color_A.png, Color_A_L.png or plain Color.png (no part: the body); heroes: Body_Color_L.png
        m = re.match(r".*_\d+(?:_(.+?))?_Color(?:_[A-Za-z])*\.png$", os.path.basename(p))
        if m:
            colors.setdefault(m.group(1) or "Body", p)
    return colors


def pick_path(name, colors, manual, folder):
    """The colour picture for a mesh, or None. Rules in order: --map, a part with the mesh's own name, a part that starts
    like the mesh name, Body1 / Body2 -> the plain Body part."""
    path = manual.get(name)
    if path:
        return os.path.join(folder, path) if not os.path.isabs(path) else path
    low = name.lower()
    for part in colors:
        if part.lower() == low:
            return colors[part]
    for part in sorted(colors, key=len):
        if part.lower().startswith(low.split("_")[0]):
            return colors[part]
    stem = re.sub(r"\d+$", "", low.split("_")[0])  # Body1 -> body
    if stem:
        for part in sorted(colors, key=len):
            if part.lower() == stem:
                return colors[part]
    return None


def hidden_meshes(js, hide):
    """Indexes of the mesh nodes named in `hide` (by mesh name or node name, any case)."""
    want = {h.lower() for h in hide}
    out = []
    for i, n in enumerate(js["nodes"]):
        if "mesh" in n and (n.get("name", "").lower() in want or js["meshes"][n["mesh"]].get("name", "").lower() in want):
            out.append(i)
    return out


def main():
    args = sys.argv[1:]
    manual = {}
    hide = []
    check = False
    pos = []
    i = 0
    while i < len(args):
        if args[i] == "--map":
            k, v = args[i + 1].split("=", 1)
            manual[k] = v
            i += 2
        elif args[i] == "--hide":
            hide.append(args[i + 1])
            i += 2
        elif args[i] == "--check":
            check = True
            i += 1
        else:
            pos.append(args[i])
            i += 1
    if len(pos) != 2:
        print(__doc__)
        sys.exit(2)
    glb, folder = pos
    js, binary = read_glb(glb)
    binary = bytearray(binary)
    colors = color_parts(folder)
    if not colors:
        sys.exit("no *_Color.png (or *_Color_A.png) files in " + folder)
    hide_nodes = hidden_meshes(js, hide)
    hidden_mesh_ids = {js["nodes"][i]["mesh"] for i in hide_nodes}
    if check:
        plan = {"assigned": {}, "unmatched": [], "hidden": [js["meshes"][m].get("name", "") for m in sorted(hidden_mesh_ids)],
                "already": []}
        for mi, mesh in enumerate(js["meshes"]):
            name = mesh.get("name", "")
            if mi in hidden_mesh_ids:
                continue
            if any("material" in p for p in mesh["primitives"]):
                plan["already"].append(name)
                continue
            path = pick_path(name, colors, manual, folder)
            if path and os.path.isfile(path):
                plan["assigned"][name] = os.path.basename(path)
            else:
                plan["unmatched"].append(name)
        print(json.dumps(plan))
        return
    for ni in hide_nodes:  # leave the node out of the scene (it stays in the file, unused)
        for n in js["nodes"]:
            if ni in n.get("children", []):
                n["children"].remove(ni)
        for sc in js.get("scenes", []):
            if ni in sc.get("nodes", []):
                sc["nodes"].remove(ni)
        js["nodes"][ni].pop("mesh", None)
        js["nodes"][ni].pop("skin", None)
        print("%-12s hidden (prop)" % js["nodes"][ni].get("name", ni))
    js.setdefault("materials", [])
    js.setdefault("images", [])
    js.setdefault("textures", [])
    js.setdefault("samplers", [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}])
    js.setdefault("bufferViews", [])
    by_file = {}
    done = 0
    for mi, mesh in enumerate(js["meshes"]):
        name = mesh.get("name", "")
        if mi in hidden_mesh_ids:
            continue
        if any("material" in p for p in mesh["primitives"]):
            continue
        path = pick_path(name, colors, manual, folder)
        if not path or not os.path.isfile(path):
            print("no texture for mesh", name)
            continue
        if path not in by_file:
            while len(binary) % 4:
                binary.append(0)
            data = open(path, "rb").read()
            js["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(data)})
            binary.extend(data)
            js["images"].append({"bufferView": len(js["bufferViews"]) - 1, "mimeType": "image/png",
                                 "name": os.path.basename(path)})
            js["textures"].append({"source": len(js["images"]) - 1, "sampler": 0})
            js["materials"].append({"name": os.path.splitext(os.path.basename(path))[0],
                                    "pbrMetallicRoughness": {"baseColorTexture": {"index": len(js["textures"]) - 1},
                                                             "metallicFactor": 0.0, "roughnessFactor": 1.0},
                                    "alphaMode": "OPAQUE", "doubleSided": True})
            by_file[path] = len(js["materials"]) - 1
        for p in mesh["primitives"]:
            p["material"] = by_file[path]
        print("%-12s <- %s" % (name, os.path.basename(path)))
        done += 1
    js["buffers"] = [{"byteLength": len(binary)}]
    # HSR meshes carry vertex colours that are shading data (ambient-occlusion and outline masks), not paint. Godot
    # multiplies them into the colour, which turned Welt brown with a red and yellow face (2026-12-13). Drop them.
    for mesh in js["meshes"]:
        for prim in mesh["primitives"]:
            prim["attributes"].pop("COLOR_0", None)
    write_glb(glb, js, bytes(binary))
    print("%d mesh(es) textured in %s" % (done, glb))


if __name__ == "__main__":
    main()
