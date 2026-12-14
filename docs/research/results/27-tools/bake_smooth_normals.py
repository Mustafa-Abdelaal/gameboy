#!/usr/bin/env python3
"""Scratch tool (research 27): write a smoothed normal into each skinned primitive's TANGENT (xyz, w=1) of a .glb,
so an inverted-hull outline can push along it (brief 06: TANGENT survives skinning, CUSTOM0 does not).
Smoothing: for each vertex, the average of the normals of the vertices that share its position (rounded to 0.1 mm)
in the same mesh AND face the same way (dot > 0 with its own normal). The same-facing rule keeps double-sided
cloth and back faces from cancelling out (found on a VRoid export, research 27).
    python3 -I bake_smooth_normals.py in.glb out.glb
The file is only read as data. Needs numpy."""
import json, struct, sys
import numpy as np

def read_glb(p):
    b = open(p, "rb").read()
    n = struct.unpack_from("<I", b, 12)[0]
    g = json.loads(b[20:20 + n])
    off = 20 + n
    bl = struct.unpack_from("<I", b, off)[0]
    return g, bytearray(b[off + 8: off + 8 + bl])

def acc(g, binb, i):
    a = g["accessors"][i]; bv = g["bufferViews"][a["bufferView"]]
    nc = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    dt = {5126: np.float32, 5123: np.uint16, 5121: np.uint8, 5125: np.uint32}[a["componentType"]]
    stride = bv.get("byteStride", 0); start = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    if stride and stride != nc * np.dtype(dt).itemsize:
        raise SystemExit("interleaved buffers not handled in this scratch tool")
    return np.frombuffer(bytes(binb[start:start + a["count"] * nc * np.dtype(dt).itemsize]), dtype=dt).reshape(a["count"], nc)

def main(src, dst):
    g, binb = read_glb(src)
    done = 0
    for mesh in g["meshes"]:
        prims = [p for p in mesh["primitives"] if "NORMAL" in p["attributes"]]
        pos = [acc(g, binb, p["attributes"]["POSITION"]).astype(np.float64) for p in prims]
        nor = [acc(g, binb, p["attributes"]["NORMAL"]).astype(np.float64) for p in prims]
        allp = np.concatenate(pos); alln = np.concatenate(nor)
        key = np.round(allp * 1e4).astype(np.int64)
        _, inv = np.unique(key, axis=0, return_inverse=True)
        inv = inv.reshape(-1)
        sm = alln.copy()
        order = np.argsort(inv, kind="stable"); cuts = np.flatnonzero(np.diff(inv[order])) + 1
        for grp in np.split(order, cuts):
            if len(grp) < 2: continue
            n = alln[grp]; same = (n @ n.T) > 0.0
            sm[grp] = same.astype(np.float64) @ n
        sm /= np.maximum(np.linalg.norm(sm, axis=1, keepdims=True), 1e-9)
        k = 0
        for p, P in zip(prims, pos):
            t = np.hstack([sm[k:k + len(P)], np.ones((len(P), 1))]).astype(np.float32); k += len(P)
            while len(binb) % 4: binb.append(0)
            g["bufferViews"].append({"buffer": 0, "byteOffset": len(binb), "byteLength": t.nbytes, "target": 34962})
            binb += t.tobytes()
            g["accessors"].append({"bufferView": len(g["bufferViews"]) - 1, "componentType": 5126, "count": len(t), "type": "VEC4"})
            p["attributes"]["TANGENT"] = len(g["accessors"]) - 1
            done += 1
    g["buffers"][0]["byteLength"] = len(binb)
    js = json.dumps(g, separators=(",", ":")).encode()
    while len(js) % 4: js += b" "
    while len(binb) % 4: binb.append(0)
    out = struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(binb)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(binb), 0x004E4942) + bytes(binb)
    open(dst, "wb").write(out)
    print("primitives with a smoothed normal in TANGENT:", done)

if __name__ == "__main__":
    main(*sys.argv[1:3])
