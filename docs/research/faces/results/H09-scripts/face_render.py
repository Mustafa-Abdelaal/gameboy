"""H09 scratch renderer: draws a hero's head from the repo's own .glb, without Godot.

A small software rasteriser (numpy + numba) with ports of the repo's toon_face.gdshader and
toon_body.gdshader (flat-ramp faces), a cast-shadow map, and Godot 4.8's AgX curve and glow
threshold. It exists to MEASURE angles, sizes and brightness, not to look finished: no outline,
no hair ramps, no rim light, no blurred glow.

  face_render.py REPO alice OUT.png --yaw 30 --pitch 0 --fov 22 --dist 0.7 --light 45 30 --expr half_smile

Yaw: camera to the hero's left is +. Pitch: camera above is +. Light yaw/pitch: same signs, both
measured from the way the head faces. FOV is vertical, as in Godot.
Needs: pip install numpy numba pillow pygltflib
"""
import argparse, json, os
import numpy as np
from numba import njit
from PIL import Image

TYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
COUNTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read(g, i, blob):
    a = g.accessors[i]
    n = COUNTS[a.type]
    if a.bufferView is None:
        out = np.zeros((a.count, n), TYPES[a.componentType])
    else:
        bv = g.bufferViews[a.bufferView]
        out = np.frombuffer(blob, TYPES[a.componentType], a.count * n, (bv.byteOffset or 0) + (a.byteOffset or 0)).reshape(-1, n)
    if a.sparse is not None:
        out = out.copy()
        s = a.sparse
        b1, b2 = g.bufferViews[s.indices.bufferView], g.bufferViews[s.values.bufferView]
        idx = np.frombuffer(blob, TYPES[s.indices.componentType], s.count, (b1.byteOffset or 0) + (s.indices.byteOffset or 0))
        out[idx] = np.frombuffer(blob, TYPES[a.componentType], s.count * n, (b2.byteOffset or 0) + (s.values.byteOffset or 0)).reshape(-1, n)
    return out


def lin(srgb):
    s = np.asarray(srgb, np.float32)
    return np.where(s <= 0.04045, s / 12.92, ((s + 0.055) / 1.055) ** 2.4)


def srgb(x):
    x = np.clip(x, 0, None)
    return np.where(x <= 0.0031308, 12.92 * x, 1.055 * np.power(np.maximum(x, 1e-9), 1 / 2.4) - 0.055)


def tex(path):
    im = np.asarray(Image.open(path).convert("RGBA"), np.float32) / 255
    out = im.copy()
    out[..., :3] = lin(im[..., :3])
    return out


def raw(path):
    return np.asarray(Image.open(path).convert("RGBA"), np.float32) / 255


ALICE_PARTS = {"Bang": ["hair"], "Body": ["hair", "body", "dress"], "Hat": ["hair", "body"], "Brow": ["face"],
               "Face": ["face"], "EyeStar": ["face"], "Face_Eye": ["eyes"], "Pupil": ["body"]}
FACE_PARTS = ("Face", "Face_Eye", "EyeStar", "Brow", "Pupil", "Face_Mask")


class Hero:
    """One hero in the pose stored in the .glb, metres, +Y up, facing +Z."""

    def __init__(self, repo, name):
        from pygltflib import GLTF2
        self.name = name
        d = f"{repo}/assets/characters/{name}"
        g = GLTF2().load(f"{d}/{name}.glb")
        blob = g.binary_blob()
        f = {x: os.path.join(d, x) for x in os.listdir(d) if x.endswith(".png")}
        pick = lambda *w: next(f[x] for x in sorted(f) if all(k in x for k in w))
        if name == "alice":
            self.tex = {"hair": tex(pick("Hair_Diffuse")), "body": tex(pick("Body_Diffuse")), "dress": tex(pick("Dress_Diffuse")),
                        "face": tex(pick("Face_Diffuse")), "eyes": tex(pick("alice_eyes_Diffuse"))}
            self.face_map = None
        else:
            body = pick("Body1_Color") if name == "welt" else pick("Body_Color")
            self.tex = {"hair": tex(pick("Hair_Color")), "body": tex(body), "face": tex(pick("Face_Color"))}
            self.face_map = raw(pick("FaceMap"))
        self.parts = []
        for n in g.nodes:
            if n.mesh is None or n.name in ("Face_Eye.UV1", "Face_Eye.UV2", "Face_Mask"):
                continue
            m = g.meshes[n.mesh]
            names = (m.extras or {}).get("targetNames") or []
            for k, p in enumerate(m.primitives):
                part = {"node": n.name, "tex": ALICE_PARTS[n.name][k] if name == "alice" else n.name.lower(),
                        "v": read(g, p.attributes.POSITION, blob).astype(np.float64),
                        "n": read(g, p.attributes.NORMAL, blob).astype(np.float64),
                        "uv": read(g, p.attributes.TEXCOORD_0, blob).astype(np.float64),
                        "f": read(g, p.indices, blob).reshape(-1, 3).astype(np.int64)}
                part["morph"] = {t: read(g, x["POSITION"], blob).astype(np.float64) for t, x in zip(names, p.targets or [])}
                self.parts.append(part)
        fv = np.concatenate([p["v"] for p in self.parts if p["node"] in ("Face", "Face_Eye")])
        self.lo, self.hi = fv.min(0), fv.max(0)
        self.height = self.hi[1] - self.lo[1]
        self.centre = np.array([0.0, (self.lo[1] + self.hi[1]) / 2, (self.lo[2] + self.hi[2]) / 2])
        self.shut = (0.0, 0.0)

    def shapes(self, expr):
        """expr: {mesh: {shape: weight}} as in face_shapes.json. Returns posed vertices per part."""
        out = []
        self.shut = (0.0, 0.0)
        for p in self.parts:
            v = p["v"]
            w = (expr or {}).get(p["node"], {})
            for k, a in w.items():
                if k in p["morph"]:
                    v = v + p["morph"][k] * a
            if p["node"] == "Face_Eye":
                self.shut = (w.get("eye_shut_l", 0.0), w.get("eye_shut_r", 0.0))
            out.append(v)
        return out


@njit(cache=True, fastmath=True)
def raster(sx, sy, w, attr, tri, part, W, H, zbuf, ids, out, cut_a, cut_on):
    """z-buffered triangles; perspective-correct attributes. w = 1/depth. cut_a: per-part alpha image lookups are done by the caller."""
    n = attr.shape[1]
    for t in range(tri.shape[0]):
        a, b, c = tri[t, 0], tri[t, 1], tri[t, 2]
        if w[a] <= 0 or w[b] <= 0 or w[c] <= 0:
            continue
        x0, y0, x1, y1, x2, y2 = sx[a], sy[a], sx[b], sy[b], sx[c], sy[c]
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        xa = max(int(np.floor(min(x0, x1, x2))), 0); xb = min(int(np.ceil(max(x0, x1, x2))), W - 1)
        ya = max(int(np.floor(min(y0, y1, y2))), 0); yb = min(int(np.ceil(max(y0, y1, y2))), H - 1)
        for y in range(ya, yb + 1):
            for x in range(xa, xb + 1):
                px, py = x + 0.5, y + 0.5
                l1 = ((px - x0) * (y2 - y0) - (x2 - x0) * (py - y0)) / area
                l2 = ((x1 - x0) * (py - y0) - (px - x0) * (y1 - y0)) / area
                l0 = 1 - l1 - l2
                if l0 < 0 or l1 < 0 or l2 < 0:
                    continue
                iw = l0 * w[a] + l1 * w[b] + l2 * w[c]
                if iw <= zbuf[y, x]:
                    continue
                if cut_on[part[t]]:
                    u = (l0 * w[a] * attr[a, 6] + l1 * w[b] * attr[b, 6] + l2 * w[c] * attr[c, 6]) / iw
                    v = (l0 * w[a] * attr[a, 7] + l1 * w[b] * attr[b, 7] + l2 * w[c] * attr[c, 7]) / iw
                    th, tw = cut_a.shape[0], cut_a.shape[1]
                    if cut_a[int(v * th) % th, int(u * tw) % tw] < 0.5:
                        continue
                zbuf[y, x] = iw
                ids[y, x] = part[t]
                for k in range(n):
                    out[y, x, k] = (l0 * w[a] * attr[a, k] + l1 * w[b] * attr[b, k] + l2 * w[c] * attr[c, k]) / iw


def sample(t, u, v):
    """bilinear, repeat"""
    h, w = t.shape[:2]
    x = u * w - 0.5; y = v * h - 0.5
    x0 = np.floor(x).astype(int); y0 = np.floor(y).astype(int)
    fx = (x - x0)[:, None]; fy = (y - y0)[:, None]
    g = lambda yy, xx: t[yy % h, xx % w]
    return (g(y0, x0) * (1 - fx) + g(y0, x0 + 1) * fx) * (1 - fy) + (g(y0 + 1, x0) * (1 - fx) + g(y0 + 1, x0 + 1) * fx) * fy


def direction(yaw, pitch):
    """unit vector from the head toward a camera or a light at this yaw and pitch"""
    y, p = np.radians(yaw), np.radians(pitch)
    return np.array([np.sin(y) * np.cos(p), np.sin(p), np.cos(y) * np.cos(p)])


class View:
    def __init__(self, hero, expr=None, yaw=0, pitch=0, dist=0.7, fov=22, roll=0, size=(1920, 1080), aim=(0, 0, 0), only=None, light=None):
        self.hero = hero
        W, H = size
        posed = hero.shapes(expr)
        self.size = size
        parts = [i for i, p in enumerate(hero.parts) if only is None or p["node"] in only]
        V, A, T, P = [], [], [], []
        base = 0
        for i in parts:
            p = hero.parts[i]
            V.append(posed[i]); A.append(np.concatenate([posed[i], p["n"], p["uv"], p["v"]], 1))
            T.append(p["f"] + base); P.append(np.full(len(p["f"]), i)); base += len(posed[i])
        V, A, T, P = np.concatenate(V), np.concatenate(A), np.concatenate(T), np.concatenate(P)
        target = hero.centre + np.asarray(aim, float)
        back = direction(yaw, pitch)
        self.cam = target + back * dist
        right = np.cross([0, 1, 0], back); right /= np.linalg.norm(right)
        up = np.cross(back, right)
        r = np.radians(roll)
        right, up = right * np.cos(r) + up * np.sin(r), up * np.cos(r) - right * np.sin(r)
        d = V - self.cam
        z = -(d @ back)
        k = H / 2 / np.tan(np.radians(fov) / 2)
        w = np.where(z > 0.05, 1 / np.maximum(z, 1e-6), -1.0)
        self.project = lambda q: (W / 2 + ((q - self.cam) @ right) * k / -((q - self.cam) @ back), H / 2 - ((q - self.cam) @ up) * k / -((q - self.cam) @ back))
        sx = W / 2 + (d @ right) * k * w; sy = H / 2 - (d @ up) * k * w
        self.z = np.zeros((H, W)); self.id = np.full((H, W), -1); self.at = np.zeros((H, W, 11))
        cut_on = np.zeros(len(hero.parts), np.bool_)
        cut = np.ones((2, 2))
        if hero.name == "alice":
            cut = hero.tex["eyes"][..., 3].copy()
            w2 = cut.shape[1] // 2
            if hero.shut[1] >= 0.95: cut[:, :w2] = 1
            if hero.shut[0] >= 0.95: cut[:, w2:] = 1
            for i, p in enumerate(hero.parts):
                cut_on[i] = p["node"] == "Face_Eye"
        raster(sx, sy, w, A, T, P, W, H, self.z, self.id, self.at, cut, cut_on)
        self.back = back
        if light is not None:
            self.cast(V, T, P, light, cut, cut_on, A)

    def cast(self, V, T, P, light, cut, cut_on, A, res=1024, half=0.45, bias=0.004, only=None):
        """orthographic shadow map round the head: 1 = lit, 0 = in a cast shadow (3x3 soft)"""
        L = direction(*light)
        r = np.cross([0, 1, 0], L); r /= np.linalg.norm(r)
        u = np.cross(L, r)
        c = self.hero.centre
        keep = np.ones(len(T), bool)
        x = ((V - c) @ r / half * 0.5 + 0.5) * res; y = ((V - c) @ u / half * 0.5 + 0.5) * res
        near = (V - c) @ L + 5.0
        z = np.zeros((res, res)); ids = np.full((res, res), -1); out = np.zeros((res, res, 11))
        raster(x, y, near, A, T[keep], P[keep], res, res, z, ids, out, cut, cut_on)
        m = self.id >= 0
        q = self.at[m][:, :3] - c
        px = ((q @ r) / half * 0.5 + 0.5) * res; py = ((q @ u) / half * 0.5 + 0.5) * res
        d = q @ L + 5.0
        s = np.zeros(len(d))
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                xi = np.clip((px + dx).astype(int), 0, res - 1); yi = np.clip((py + dy).astype(int), 0, res - 1)
                s += (z[yi, xi] <= d + bias)
        self.shadow = np.ones(self.id.shape); self.shadow[m] = s / 9

    def mask(self, *nodes):
        want = [i for i, p in enumerate(self.hero.parts) if p["node"] in nodes]
        return np.isin(self.id, want)

    def shade(self, light=(30, 30), key=1.0, key_color=(1, 1, 1), ambient=(0.3, 0.3, 0.35), softness=0.03,
              shadow_color=(0.875, 0.749, 0.776), receive=1.0, face_mode="map", head_yaw=0.0):
        """linear light before exposure. face_mode: map = painted map, normal = surface shape, flat = no face shadow"""
        H, W = self.id.shape
        out = np.zeros((H, W, 3))
        L = direction(*light)
        cast = getattr(self, "shadow", np.ones((H, W)))
        self.lit = np.full((H, W), np.nan)
        for i, p in enumerate(self.hero.parts):
            m = self.id == i
            if not m.any():
                continue
            a = self.at[m]
            alb = sample(self.hero.tex[p["tex"]], a[:, 6], a[:, 7])[:, :3]
            nrm = a[:, 3:6] / np.linalg.norm(a[:, 3:6], axis=1, keepdims=True)
            face = p["node"] in FACE_PARTS
            sh = 1 - receive * (1 - cast[m])
            if face and face_mode == "map" and self.hero.face_map is not None:
                lit = face_lit(self.hero.face_map, a[:, 6], a[:, 7], light[0], softness)
            elif face and face_mode == "flat":
                lit = np.ones(len(a))
            else:
                hl = nrm @ L * 0.5 + 0.5
                t = np.clip((hl - 0.5 + softness) / (2 * softness), 0, 1); lit = t * t * (3 - 2 * t)
            lit = lit * sh
            self.lit[m] = lit
            s = np.asarray(shadow_color, float)
            c = s + (1 - s) * lit[:, None]
            out[m] = alb * (c * np.asarray(key_color) * key + np.asarray(ambient))
        self.linear = out
        return out


def face_lit(face_map, u, v, light_yaw, softness):
    """port of toon_face.gdshader light(): head forward +Z, head right -X; light flattened onto the head's level plane"""
    f = np.cos(np.radians(light_yaw)); r = -np.sin(np.radians(light_yaw))   # dot(light, forward), dot(light, right)
    uu = 1 - u if r > 0 else u
    thr = sample(face_map, uu, v)[:, 3]
    fdl = f * 0.5 + 0.5
    lo, hi = 1 - thr - softness, 1 - thr + softness
    t = np.clip((fdl - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


# --- Godot 4.8 AgX (tonemap.glsl + environment_storage.cpp, tag 4.8-stable) ---------------------
IN = np.array([[0.544814746488245, 0.140416948464053, 0.0888104196149096], [0.373787398372697, 0.754137554567394, 0.178871756420858], [0.0813978551390581, 0.105445496968552, 0.732317823964232]])
OUT = np.array([[1.96488741169489, -0.299313364904742, -0.164352742528393], [-0.855988495690215, 1.32639796461980, -0.238183969428088], [-0.108898916004672, -0.0270845997150571, 1.40253671195648]])


def agx(x, white=16.29, contrast=1.25):
    c = 0.18; top = 1 - c
    a = (1 / c - 1) * c ** contrast
    den = c ** contrast + a
    slope = contrast * c ** (contrast - 1) * a / den ** 2
    w = (white - c) ** 2 / top * slope
    x = np.maximum(x, 0) @ IN
    s = x - c; ss = slope * s
    s = ss * (1 + s / w) / (1 + ss / top) + c
    t = np.power(x, contrast); t = t / (t + a)
    x = np.minimum(np.where(x < c, t, s), 1.0)
    return x @ OUT


def picture(linear, exposure=1.0, white=16.29, contrast=1.25, saturation=1.0, glow=None):
    c = linear * exposure
    if glow is not None:
        c = c + glow * exposure - c * glow * exposure / white
    c = agx(c, white, contrast)
    c = srgb(c)
    if saturation != 1.0:
        g = c @ np.array([0.2126, 0.7152, 0.0722])
        c = g[..., None] + (c - g[..., None]) * saturation
    return np.clip(c, 0, 1)


def save(path, rgb, bg=(0.16, 0.17, 0.22), mask=None):
    im = rgb.copy()
    if mask is not None:
        im[~mask] = bg
    Image.fromarray((im * 255 + 0.5).astype(np.uint8)).save(path)


def expressions(repo, hero="alice"):
    d = json.load(open(f"{repo}/pipeline/{hero}/face_shapes.json"))["expressions"]
    return {k: x.get("shapes", {}) for k, x in d.items()}


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("repo"); ap.add_argument("hero"); ap.add_argument("out")
    for k, d in (("yaw", 0), ("pitch", 0), ("roll", 0), ("fov", 22), ("dist", 0.7)):
        ap.add_argument("--" + k, type=float, default=d)
    ap.add_argument("--light", type=float, nargs=2, default=(35, 30)); ap.add_argument("--expr", default="neutral")
    ap.add_argument("--mode", default="map")
    a = ap.parse_args()
    h = Hero(a.repo, a.hero)
    e = expressions(a.repo).get(a.expr) if a.hero == "alice" else None
    v = View(h, e, a.yaw, a.pitch, a.dist, a.fov, a.roll, light=a.light)
    save(a.out, picture(v.shade(a.light, face_mode="flat" if a.hero == "alice" else a.mode)), mask=v.id >= 0)
