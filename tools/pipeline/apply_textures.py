#!/usr/bin/env python3
"""Give a rigged .glb that has UV maps but no materials its colour textures, in place.

Made for Honkai: Star Rail exports (the hsr-export skill): the FBX has no embedded pictures, the PNGs come in a
separate textures/ folder named Avatar_<Name>_<NN>_<Part>_Color.png.

    python3 -I tools/pipeline/apply_textures.py <model.glb> <textures folder> [--map Mesh=File.png ...]

By default a mesh gets the *_Color.png whose part name starts like the mesh name (Body -> Body1, Face and
Face_Mask -> Face, Hair -> Hair). Use --map for anything else. Only the colour pictures are used; the toon
ramps and light maps of the game's shaders do not carry over. The alpha channel of those PNGs is a shader mask,
so the material ignores it (alphaMode OPAQUE). Meshes that already have a material are left alone.
"""
import glob
import os
import re
import struct
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "anim"))
from unity_anim_to_glb import read_glb, write_glb  # noqa: E402


def main():
    args = sys.argv[1:]
    manual = {}
    pos = []
    i = 0
    while i < len(args):
        if args[i] == "--map":
            k, v = args[i + 1].split("=", 1)
            manual[k] = v
            i += 2
        else:
            pos.append(args[i])
            i += 1
    if len(pos) != 2:
        print(__doc__)
        sys.exit(2)
    glb, folder = pos
    js, binary = read_glb(glb)
    binary = bytearray(binary)
    colors = {}
    for p in sorted(glob.glob(os.path.join(folder, "*_Color*.png")), key=len):  # plain *_Color.png first
        m = re.match(r".*_\d+_(.+?)_Color(?:_[A-Za-z])?\.png$", p)  # monsters: Body_Color_A.png
        if m:
            colors.setdefault(m.group(1), p)
    if not colors:
        sys.exit("no *_Color.png (or *_Color_A.png) files in " + folder)
    js.setdefault("materials", [])
    js.setdefault("images", [])
    js.setdefault("textures", [])
    js.setdefault("samplers", [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}])
    js.setdefault("bufferViews", [])
    by_file = {}
    done = 0
    for mesh in js["meshes"]:
        name = mesh.get("name", "")
        if any("material" in p for p in mesh["primitives"]):
            continue
        path = manual.get(name)
        if path:
            path = os.path.join(folder, path) if not os.path.isabs(path) else path
        else:
            for part in sorted(colors, key=len):
                if part.lower().startswith(name.lower().split("_")[0]):
                    path = colors[part]
                    break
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
