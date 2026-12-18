#!/usr/bin/env python3
"""Numbers about a rigged .glb, and a check that two of them match (used to prove `tools/pipeline.sh hsr` rebuilds a hero).

    python3 -I tools/pipeline/glb_compare.py <a.glb>                  print bones, height, pictures
    python3 -I tools/pipeline/glb_compare.py <a.glb> <b.glb>          also compare; exit 0 if same bone count, same
                                                                      pictures (name and bytes) and heights within 1 cm

Height = the vertical extent of every mesh that is still in the model (vertex positions, y axis; the model is in
metres once rescale_mesh has run). Standard library only; the files are only read.
"""
import hashlib
import json
import os
import struct
import sys


def read_glb(path):
    """(json dict, binary bytes) of a .glb."""
    with open(path, "rb") as f:
        data = f.read()
    if data[:4] != b"glTF":
        raise ValueError("not a .glb: " + path)
    off, js, binary = 12, None, b""
    while off < len(data):
        n, kind = struct.unpack("<I4s", data[off:off + 8])
        chunk = data[off + 8:off + 8 + n]
        if kind == b"JSON":
            js = json.loads(chunk)
        elif kind == b"BIN\x00":
            binary = chunk
        off += 8 + n
    return js, binary


def mesh_names(js):
    """Names of the meshes that are used by a node (a hidden prop has no node with a mesh any more)."""
    return [js["meshes"][n["mesh"]].get("name", "") for n in js["nodes"] if "mesh" in n]


def height_of(js):
    """Vertical extent of the used meshes, or 0.0 when there are none."""
    lo, hi = None, None
    for n in js["nodes"]:
        if "mesh" not in n:
            continue
        for prim in js["meshes"][n["mesh"]]["primitives"]:
            acc = js["accessors"][prim["attributes"]["POSITION"]]
            if "min" not in acc:
                continue
            lo = acc["min"][1] if lo is None else min(lo, acc["min"][1])
            hi = acc["max"][1] if hi is None else max(hi, acc["max"][1])
    return 0.0 if lo is None else hi - lo


def glb_height(path):
    return height_of(read_glb(path)[0])


def summary(path):
    js, binary = read_glb(path)
    images = {}
    for im in js.get("images", []):
        bv = js["bufferViews"][im["bufferView"]]
        data = binary[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
        images[im.get("name", "?")] = hashlib.sha1(data).hexdigest()[:12]
    bones = len(js["skins"][0]["joints"]) if js.get("skins") else 0
    return {"file": path, "bones": bones, "height": height_of(js), "meshes": sorted(mesh_names(js)), "images": images}


def show(s):
    print("%s\n  bones %d, height %.4f m, meshes %s" % (s["file"], s["bones"], s["height"], ", ".join(s["meshes"])))
    for name, h in sorted(s["images"].items()):
        print("  picture %-45s %s" % (name, h))


def compare(a, b):
    """(ok, list of lines). Same bone count, same pictures, heights within 1 cm."""
    lines, ok = [], True
    if a["bones"] != b["bones"]:
        ok = False
    lines.append("bones:   %d vs %d  %s" % (a["bones"], b["bones"], "same" if a["bones"] == b["bones"] else "DIFFERENT"))
    same_pics = a["images"] == b["images"]
    ok = ok and same_pics
    lines.append("pictures: %d vs %d  %s" % (len(a["images"]), len(b["images"]), "same names and bytes" if same_pics else "DIFFERENT"))
    if not same_pics:
        for k in sorted(set(a["images"]) | set(b["images"])):
            if a["images"].get(k) != b["images"].get(k):
                lines.append("   %s: %s vs %s" % (k, a["images"].get(k), b["images"].get(k)))
    dh = abs(a["height"] - b["height"])
    close = dh <= 0.01
    ok = ok and close
    lines.append("height:  %.4f m vs %.4f m, difference %.2f cm  %s" % (a["height"], b["height"], dh * 100, "within 1 cm" if close else "TOO FAR APART"))
    return ok, lines


def main(argv):
    if not 1 <= len(argv) <= 2:
        print(__doc__)
        return 2
    sa = summary(argv[0])
    show(sa)
    if len(argv) == 1:
        return 0
    sb = summary(argv[1])
    show(sb)
    ok, lines = compare(sa, sb)
    print("\n".join(lines))
    print("RESULT: " + ("SAME" if ok else "DIFFERENT"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
