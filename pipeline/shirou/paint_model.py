#!/usr/bin/env python3
"""Two fixes on the converted school uniform model, before the character pipeline reads it.

  uv run --with numpy --with pillow python -I pipeline/shirou/paint_model.py inbox/shirou/converted/shirou_uniform.glb pipeline/shirou/source/shirou_uniform.glb

1. Clothes: the download has one flat tan for jacket and trousers. Soft folds and shadows are painted the way the
   owner's 2D pictures (inbox/shirou/Shiro Uniform) draw them. The shapes are placed in front and back view (metres),
   and each triangle gets its own square of a new picture, so no two places share paint.
2. Mouth: the closed mouth is an invisible slit, so smile and frown did not show. A thin line is added along both
   lips; it copies their face shapes, so it follows every expression.
The inside of the open mouth is painted dark.
The hair and the tan are also made a little deeper, so they stay auburn and tan in the game's light.
It also writes each bone as position and turn instead of one matrix, so the pipeline can read where the bones are.
"""
import io, json, struct, sys
from pathlib import Path
import numpy as np
from PIL import Image

SHADOW = np.array([0.79, 0.72, 0.72])  # shadow tan / lit tan in the 2D pictures
LIGHT = np.array([1.05, 1.05, 1.04])
LINE_RGB = (112, 58, 48)
# The download paints the inside of the mouth salmon and the tongue pale pink: open, it read as a pink blob, like lipstick.
MOUTH_RGB = {(237, 115, 119): (112, 48, 44), (255, 175, 200): (200, 104, 100)}
# Our warm stage light and toon shading lift the download's colours to orange; deeper ones land on auburn and tan.
HAIR_TONE = np.array([0.74, 0.68, 0.74])
TAN_TONE = np.array([0.80, 0.79, 0.85])
SIZE, PAD = 2048, 3

# Folds: x0, y0, x1, y1, half width, strength. Metres, front view (x to his left side is +). Pointed at both ends.
FRONT = [
    # waist: cloth pulled toward the closing
    (-0.125, 1.145, -0.030, 1.100, 0.014, 1.0), (-0.115, 1.085, -0.045, 1.070, 0.008, 0.8),
    (0.125, 1.120, 0.035, 1.075, 0.012, 1.0), (0.110, 1.165, 0.060, 1.140, 0.007, 0.7),
    (-0.020, 1.095, -0.075, 0.990, 0.011, 0.8), (0.030, 1.060, 0.085, 0.950, 0.013, 0.8),
    (-0.110, 0.960, -0.070, 0.880, 0.010, 0.7),
    # chest and armpits
    (-0.140, 1.310, -0.075, 1.205, 0.017, 1.0), (0.140, 1.310, 0.080, 1.215, 0.015, 1.0),
    (-0.070, 1.375, -0.110, 1.320, 0.006, 0.6),
    # sides of the body
    (-0.135, 1.230, -0.110, 1.020, 0.022, 0.9), (0.135, 1.230, 0.112, 1.030, 0.020, 0.9),
    # upper arms and elbows (arms slope down and outward)
    (0.185, 1.270, 0.295, 1.185, 0.013, 0.9), (-0.185, 1.268, -0.300, 1.180, 0.013, 0.9),
    (0.300, 1.228, 0.335, 1.165, 0.011, 1.0), (-0.300, 1.228, -0.337, 1.163, 0.011, 1.0),
    (0.325, 1.170, 0.385, 1.165, 0.008, 0.9), (-0.325, 1.170, -0.383, 1.167, 0.008, 0.9),
    (0.365, 1.115, 0.455, 1.040, 0.012, 0.8), (-0.365, 1.115, -0.455, 1.040, 0.012, 0.8),
    # trousers: crotch, thighs, knees, bunching above the shoes
    (0.000, 0.885, 0.026, 0.690, 0.016, 1.0), (0.000, 0.885, -0.026, 0.700, 0.016, 1.0),
    (0.005, 0.865, 0.095, 0.800, 0.009, 0.8), (-0.005, 0.860, -0.095, 0.790, 0.009, 0.8),
    (0.115, 0.800, 0.070, 0.640, 0.010, 0.6), (-0.115, 0.790, -0.075, 0.650, 0.010, 0.6),
    (0.045, 0.560, 0.120, 0.515, 0.011, 0.9), (-0.045, 0.555, -0.120, 0.520, 0.011, 0.9),
    (0.055, 0.500, 0.100, 0.470, 0.007, 0.7), (-0.060, 0.492, -0.105, 0.462, 0.007, 0.7),
    (0.035, 0.235, 0.120, 0.180, 0.011, 1.0), (-0.035, 0.230, -0.120, 0.185, 0.011, 1.0),
    (0.040, 0.160, 0.115, 0.135, 0.008, 0.9), (-0.040, 0.158, -0.115, 0.138, 0.008, 0.9),
    (0.045, 0.400, 0.052, 0.270, 0.010, 0.5), (-0.045, 0.400, -0.052, 0.270, 0.010, 0.5),
]
BACK = [
    (-0.130, 1.330, -0.050, 1.210, 0.013, 0.8), (0.130, 1.330, 0.050, 1.210, 0.013, 0.8),
    (-0.100, 1.130, -0.010, 1.085, 0.014, 1.0), (0.100, 1.135, 0.015, 1.095, 0.012, 1.0),
    (-0.090, 1.050, 0.000, 1.040, 0.008, 0.8), (-0.135, 1.230, -0.110, 1.020, 0.022, 0.8), (0.135, 1.230, 0.112, 1.030, 0.020, 0.8),
    (0.300, 1.228, 0.335, 1.165, 0.012, 1.0), (-0.300, 1.228, -0.337, 1.163, 0.012, 1.0),
    (0.180, 1.280, 0.280, 1.200, 0.012, 0.7), (-0.180, 1.280, -0.280, 1.200, 0.012, 0.7),
    (0.040, 0.545, 0.115, 0.520, 0.012, 1.0), (-0.040, 0.545, -0.115, 0.520, 0.012, 1.0),
    (0.000, 0.870, 0.020, 0.660, 0.014, 1.0), (0.000, 0.870, -0.020, 0.660, 0.014, 1.0),
    (0.035, 0.225, 0.120, 0.185, 0.011, 1.0), (-0.035, 0.225, -0.120, 0.185, 0.011, 1.0),
]


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def folds(x, y, strokes):
    """Each fold is a long, thin shadow: a crisp edge underneath and a fade above, as a brush would draw it."""
    out = np.zeros(len(x))
    for x0, y0, x1, y1, w, s in strokes:
        cx, cy, dx, dy = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) * 1.3, (y1 - y0) * 1.3
        length = np.hypot(dx, dy)
        ux, uy = dx / length, dy / length
        if uy * ux > 0:  # the fade is always on the upper side
            ux, uy = -ux, -uy
        along = (x - cx) * ux + (y - cy) * uy
        across = (x - cx) * -uy + (y - cy) * ux
        if ux < 0:
            across = -across
        width = w * 0.8 * np.clip(1 - (2 * along / length) ** 2, 0, 1)
        band = smooth(-width * 0.6 - 0.0015, -width * 0.6 + 0.0015, across) * smooth(width * 2.2 + 0.001, 0, across)
        out = np.maximum(out, s * band * (width > 0.0004))
    return out


def shade(pos, nor, trousers):
    """Colour factor per point from where it is on the body and which way it faces."""
    x, y, nz = pos[:, 0], pos[:, 1], nor[:, 2]
    dark = smooth(-0.15, 0.25, nz) * folds(x, y, FRONT) + smooth(0.15, -0.25, nz) * folds(x, y, BACK)
    # the side turned away from the sky: under the arms, the inner legs, under hems
    dark = np.maximum(dark, 0.85 * smooth(-0.25, -0.6, nor[:, 1]))
    if trousers:  # the jacket's hem throws a shadow on the trousers, and the inner legs are darker
        dark = np.maximum(dark, 0.9 * smooth(0.815, 0.845, y))
        dark = np.maximum(dark, 0.75 * smooth(-0.3, -0.75, nor[:, 0] * np.sign(x)) * smooth(0.95, 0.8, y))
    dark = np.clip(dark, 0, 1)[:, None]
    light = (smooth(0.45, 0.95, nor[:, 1] * 0.7 + nz * 0.5) * smooth(1.2, 1.36, y))[:, None]
    return (1 - dark + dark * SHADOW) * (1 + light * (LIGHT - 1))


class Model:
    def __init__(self, path):
        b = path.read_bytes()
        n = struct.unpack_from("<I", b, 12)[0]
        self.j, self.bin = json.loads(b[20:20 + n]), bytearray(b[28 + n:])

    def read(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        t = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        return np.frombuffer(bytes(self.bin), t, a["count"] * k, v.get("byteOffset", 0)).reshape(-1, k)

    def view(self, data):
        self.bin += b"\0" * (-len(self.bin) % 4)
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data)})
        self.bin += data
        return len(self.j["bufferViews"]) - 1

    def add(self, a, kind, box=False):
        code = {"float32": 5126, "uint32": 5125, "uint16": 5123}[a.dtype.name]
        row = {"bufferView": self.view(np.ascontiguousarray(a).tobytes()), "componentType": code, "count": len(a), "type": kind}
        if box:
            row["min"], row["max"] = a.min(0).tolist(), a.max(0).tolist()
        self.j["accessors"].append(row)
        return len(self.j["accessors"]) - 1

    def picture(self, material):
        tex = self.j["materials"][material]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
        v = self.j["bufferViews"][self.j["images"][self.j["textures"][tex]["source"]]["bufferView"]]
        return Image.open(io.BytesIO(bytes(self.bin[v["byteOffset"]:v["byteOffset"] + v["byteLength"]]))).convert("RGB")

    def material(self, name, picture):
        png = io.BytesIO()
        picture.save(png, "PNG")
        self.j["images"].append({"name": name, "mimeType": "image/png", "bufferView": self.view(png.getvalue())})
        self.j["textures"].append({"source": len(self.j["images"]) - 1, "sampler": 0})
        self.j["materials"].append({"name": name, "doubleSided": True, "pbrMetallicRoughness": {
            "baseColorTexture": {"index": len(self.j["textures"]) - 1}, "metallicFactor": 0, "roughnessFactor": 0.9}})
        return len(self.j["materials"]) - 1

    def save(self, path):
        self.bin += b"\0" * (-len(self.bin) % 4)
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        js = json.dumps(self.j).encode()
        js += b" " * (-len(js) % 4)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(self.bin)) + struct.pack("<I4s", len(js), b"JSON")
                         + js + struct.pack("<I4s", len(self.bin), b"BIN\0") + bytes(self.bin))


def paint_clothes(m):
    """Jacket, shirt and trousers: split the triangles apart and give each its own half of a square in a new picture."""
    prims = [(mesh["name"], p) for mesh in m.j["meshes"] if mesh["name"] in ("Shirt", "Pants") for p in mesh["primitives"]]
    total = sum(len(m.read(p["indices"])) // 3 for _, p in prims)
    across = int(np.ceil(np.sqrt((total + 1) // 2)))
    cell = SIZE // across
    atlas = np.zeros((SIZE, SIZE, 3))
    yy, xx = np.mgrid[0:cell, 0:cell] + 0.5
    lo, hi = PAD, cell - PAD
    halves = []
    for upper in (False, True):  # corners of the two right triangles in a square
        c = np.array([[lo, lo], [hi - PAD, lo], [lo, hi - PAD]], float) if not upper else np.array([[hi, hi], [lo + PAD, hi], [hi, lo + PAD]], float)
        mask = (xx + yy > cell) if upper else (xx + yy <= cell)
        px = np.stack([xx[mask], yy[mask]], 1)
        e = np.linalg.inv(np.column_stack([c[1] - c[0], c[2] - c[0]]))
        bc = (px - c[0]) @ e.T
        halves.append((c, mask, np.column_stack([1 - bc.sum(1), bc])))
    done, new_prims = 0, []
    for part, p in prims:
        idx = m.read(p["indices"]).ravel().astype(int)
        attr = {k: m.read(a) for k, a in p["attributes"].items()}
        old = np.asarray(m.picture(p["material"]), float)
        h, w = old.shape[:2]
        uv = np.zeros((len(idx), 2), "f4")
        for t in range(len(idx) // 3):
            tri = idx[t * 3:t * 3 + 3]
            slot = done // 2
            origin = np.array([slot % across, slot // across]) * cell
            corners, mask, bc = halves[done % 2]
            uv[t * 3:t * 3 + 3] = (origin + corners) / SIZE
            pos = bc @ attr["POSITION"][tri]
            nor = bc @ attr["NORMAL"][tri]
            nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-6)
            inside = np.clip(bc, 0, 1)
            at = (inside / inside.sum(1, keepdims=True)) @ attr["TEXCOORD_0"][tri]
            at = (at % 1.0 * [w, h]).astype(int)
            colour = old[np.clip(at[:, 1], 0, h - 1), np.clip(at[:, 0], 0, w - 1)]
            square = atlas[origin[1]:origin[1] + cell, origin[0]:origin[0] + cell]
            square[mask] = colour * shade(pos, nor, part == "Pants")
            done += 1
        new_prims.append((p, idx, attr, uv))
    material = m.material("Uniform_painted", Image.fromarray(np.clip(atlas * TAN_TONE, 0, 255).astype("uint8")))
    for p, idx, attr, uv in new_prims:
        kinds = {"POSITION": "VEC3", "NORMAL": "VEC3", "JOINTS_0": "VEC4", "WEIGHTS_0": "VEC4"}
        p["attributes"] = {k: m.add(attr[k][idx], kind, k == "POSITION") for k, kind in kinds.items()}
        p["attributes"]["TEXCOORD_0"] = m.add(uv, "VEC2")
        p["indices"] = m.add(np.arange(len(idx), dtype="uint32"), "SCALAR")
        p["material"] = material


def deepen_hair(m):
    """Hair and eyebrows share one picture."""
    mat = next(x for x in m.j["materials"] if x["name"] == "Hair")
    i = m.j["materials"].index(mat)
    png = io.BytesIO()
    Image.fromarray((np.asarray(m.picture(i), float) * HAIR_TONE).astype("uint8")).save(png, "PNG")
    tex = mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    m.j["images"][m.j["textures"][tex]["source"]]["bufferView"] = m.view(png.getvalue())


def plain_bones(m):
    """The converter stores each bone as one 4x4 matrix; the pipeline's bone checks read position and turn apart."""
    for node in m.j["nodes"]:
        if "matrix" not in node:
            continue
        g = np.array(node.pop("matrix"), float).reshape(4, 4).T
        u, _, vt = np.linalg.svd(g[:3, :3])
        r = u @ vt
        q = np.array([np.sqrt(max(0.0, 1 + r[0, 0] - r[1, 1] - r[2, 2])), np.sqrt(max(0.0, 1 - r[0, 0] + r[1, 1] - r[2, 2])),
                      np.sqrt(max(0.0, 1 - r[0, 0] - r[1, 1] + r[2, 2])), np.sqrt(max(0.0, 1 + r[0, 0] + r[1, 1] + r[2, 2]))]) / 2
        big = int(q.argmax())  # the other three follow from the largest one, which keeps the signs right
        with np.errstate(divide="ignore", invalid="ignore"):  # only the row picked by `big` is used
            x, y, z, w = {0: (q[0], (r[0, 1] + r[1, 0]) / 4 / q[0], (r[0, 2] + r[2, 0]) / 4 / q[0], (r[2, 1] - r[1, 2]) / 4 / q[0]),
                          1: ((r[0, 1] + r[1, 0]) / 4 / q[1], q[1], (r[1, 2] + r[2, 1]) / 4 / q[1], (r[0, 2] - r[2, 0]) / 4 / q[1]),
                          2: ((r[0, 2] + r[2, 0]) / 4 / q[2], (r[1, 2] + r[2, 1]) / 4 / q[2], q[2], (r[1, 0] - r[0, 1]) / 4 / q[2]),
                          3: ((r[2, 1] - r[1, 2]) / 4 / q[3], (r[0, 2] - r[2, 0]) / 4 / q[3], (r[1, 0] - r[0, 1]) / 4 / q[3], q[3])}[big]
        node["translation"], node["rotation"] = g[:3, 3].tolist(), [float(x), float(y), float(z), float(w)]


def mouth_colours(m):
    mat = next(i for i, x in enumerate(m.j["materials"]) if x["name"] == "mouth")
    pic = np.asarray(m.picture(mat)).copy()
    for old, new in MOUTH_RGB.items():
        pic[np.abs(pic.astype(int) - old).max(2) < 8] = new
    png = io.BytesIO()
    Image.fromarray(pic).save(png, "PNG")
    tex = m.j["materials"][mat]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    m.j["images"][m.j["textures"][tex]["source"]]["bufferView"] = m.view(png.getvalue())


def mouth_line(m):
    face = next(x for x in m.j["meshes"] if x["name"] == "Face")
    names = [x["name"] for x in m.j["materials"]]
    skin = next(p for p in face["primitives"] if names[p["material"]] == "skin")
    pos, idx = m.read(skin["attributes"]["POSITION"]), m.read(skin["indices"]).reshape(-1, 3).astype(int)
    edges = {}
    for t in idx:
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            edges.setdefault((min(a, b), max(a, b)), []).append(t)
    mouth = m.read(next(p for p in face["primitives"] if names[p["material"]] == "mouth")["attributes"]["POSITION"])
    front = mouth[mouth[:, 2] > mouth[:, 2].max() - 0.02]
    lip_y, half = 1.4740, np.abs(front[:, 0]).max()
    opening = next(t["POSITION"] for n, t in zip(face["extras"]["targetNames"], skin["targets"]) if n == "a")
    moved = m.read(opening)
    out_pos, out_src, out_tri = [], [], []
    for (a, b), tris in edges.items():
        if len(tris) != 1 or max(abs(pos[a][1] - lip_y), abs(pos[b][1] - lip_y)) > 0.002 or max(abs(pos[a][0]), abs(pos[b][0])) > 0.02:
            continue
        upper = pos[tris[0]][:, 1].mean() > lip_y  # the skin on that side of the slit
        base = len(out_pos)
        for i in (a, b):
            taper = max(0.0, 1 - (pos[i][0] / 0.0165) ** 2) ** 0.5
            wide = (0.0011 if upper else 0.0005) * taper
            for dy in (0.0, wide if upper else -wide):
                out_pos.append(pos[i] + [0, dy, 0.0006])
                out_src.append(i)
        out_tri += [[base, base + 2, base + 3], [base, base + 3, base + 1]]
    assert len(out_tri) >= 8, "the mouth slit was not found"
    out_pos, out_src, out_tri = np.array(out_pos, "f4"), np.array(out_src), np.array(out_tri)
    flip = np.cross(out_pos[out_tri[:, 1]] - out_pos[out_tri[:, 0]], out_pos[out_tri[:, 2]] - out_pos[out_tri[:, 0]])[:, 2] < 0
    out_tri[flip] = out_tri[flip][:, ::-1]
    attr = {"POSITION": m.add(out_pos, "VEC3", True),
            "NORMAL": m.add(np.tile(np.float32([0, 0, 1]), (len(out_pos), 1)), "VEC3"),
            "TEXCOORD_0": m.add(np.full((len(out_pos), 2), 0.5, "f4"), "VEC2"),
            "JOINTS_0": m.add(m.read(skin["attributes"]["JOINTS_0"])[out_src], "VEC4"),
            "WEIGHTS_0": m.add(m.read(skin["attributes"]["WEIGHTS_0"])[out_src], "VEC4")}
    targets = [{"POSITION": m.add(m.read(t["POSITION"])[out_src], "VEC3", True),
                "NORMAL": m.add(np.zeros((len(out_pos), 3), "f4"), "VEC3")} for t in skin["targets"]]
    face["primitives"].append({"attributes": attr, "targets": targets,
                               "indices": m.add(out_tri.astype("uint32").ravel(), "SCALAR"),
                               "material": m.material("mouth_line", Image.new("RGB", (8, 8), LINE_RGB))})
    print(f"mouth line: {len(out_tri)} triangles, half width {half:.3f} m, opening moves {np.abs(moved[out_src]).max():.4f} m")


if __name__ == "__main__":
    model = Model(Path(sys.argv[1]))
    paint_clothes(model)
    deepen_hair(model)
    mouth_line(model)
    mouth_colours(model)
    plain_bones(model)
    model.save(Path(sys.argv[2]))
    print("saved " + sys.argv[2])
