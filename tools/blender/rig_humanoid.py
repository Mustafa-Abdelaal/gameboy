"""Give a standing model without bones a skeleton and skin weights, without the Mixamo website.

    tools/blender/run_blender.sh tools/blender/rig_humanoid.py <id> [--measure] [--sheet DIR] [--no-export]

(skin weights = which bone moves which part of the surface, and how much)

Needs pipeline/<id>/manifest.json ("source"), pipeline/<id>/work/<id>_prep.prep.json (from `tools/pipeline.sh prep`) and the
recipe pipeline/<id>/rig.json. Writes pipeline/<id>/work/<id>_rigged.glb: true size in metres, the 65 bones with Mixamo names
plus the cloth and hair chains of the recipe, so `tools/pipeline.sh style` and `import` carry on as after a Mixamo download.

All positions are metres in the prepared model: x = her left, y = behind her, z = up, feet at 0. The recipe holds:
  joints       bone name without "mixamorig:" -> [x, y, z]. Only the left side; the right one is mirrored unless it is given.
               Fingers: "LeftHandIndex": four points, knuckle to tip.
  body_pieces  the pieces that make up the closed body. They fill the solid the weights spread through; hair and capes stay out.
  cuts         planes the weights may not cross, e.g. {"axis": "x", "at": 0, "below": 0.85} between the legs.
  spread       how wide a joint bends (0.5 = tight, 2 = soft). bone_pull: bone -> factor, above 1 the bone reaches less far.
  chains       name -> {"parent": bone, "path": [[x, y, z], ...], "bones": n}
  rules        the pieces that do not simply follow the body, first to last, a later one wins. Each selects points with "pieces",
               and optionally "box" [[x0,y0,z0],[x1,y1,z1]] (null = open) or "islands" (loose parts, numbered by --measure), and has one of
                 "bone": "Head"        rigid on one bone
                 "chains": [names]     cloth or hair on those chains
                 "body": {bone: share} fixed shares
                 "stiff": true         every loose part moves as one hard thing, with the part of the body it sits on
                 "replace": {a: b}     follows the body, but b takes what a would have moved (a sleeve must not follow the lower arm)
                 "like": [pieces]      moves like the nearest place of those pieces (skin under a dress, a belt on it). "fade": metres
                                       above the low side of the box where it takes over; "inset": metres the surface is pushed in,
                                       so skin that nobody sees cannot come through the cloth
               or none of these: follows the body like the default. Plus "smooth": rounds of evening out.
               A chain may have "hang": a second path, the way it hangs at rest when the model shows it flying in the wind.
  shrink       [{"pieces": [..], "about": [x, y, z], "by": 0.7}]: makes a very big cape smaller (give its chain the same way).
  hide         [{"pieces": [..], "box": .., "under": [cloth pieces], "within": 0.04, "rings": 1}]: takes out skin that lies less than
               "within" metres under that cloth, so it can never come through; "rings" rows of faces stay along the cloth's edge.
  colours      piece -> [r, g, b] for a piece without a picture that came out plain white. drop_pieces: left out.
  template     a rigged glb whose T-pose gives the pose at rest of arms, hands and legs (default: Kiana's), because the shared
               clips count from there. The surface itself stays bound in the pose it was modelled in.
--measure prints the size of every piece and the middle of the limbs at many heights, to choose the joints from.
--sheet writes pictures of the model in test poses (T-pose, arms up, crouch ...), so bad weights show before the game does.
"""
import json
import math
import os
import struct
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pipeline_common as pc  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PREFIX = "mixamorig:"
TEMPLATE = "assets/characters/kiana_rigged.glb"
FINGERS = ("Thumb", "Index", "Middle", "Ring", "Pinky")
VOXEL = 0.008      # metres, the grid the body solid is built on
TO_GLTF = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)  # Blender axes -> glTF axes

# child joints decide where a bone points; the ones without a child here get an explicit end
TREE = [("Hips", None), ("Spine", "Hips"), ("Spine1", "Spine"), ("Spine2", "Spine1"), ("Neck", "Spine2"), ("Head", "Neck"),
        ("HeadTop_End", "Head")]
for _s in ("Left", "Right"):
    TREE += [(_s + "Shoulder", "Spine2"), (_s + "Arm", _s + "Shoulder"), (_s + "ForeArm", _s + "Arm"), (_s + "Hand", _s + "ForeArm")]
    for _f in FINGERS:
        TREE += [("%sHand%s1" % (_s, _f), _s + "Hand")]
        TREE += [("%sHand%s%d" % (_s, _f, _i), "%sHand%s%d" % (_s, _f, _i - 1)) for _i in (2, 3, 4)]
    TREE += [(_s + "UpLeg", "Hips"), (_s + "Leg", _s + "UpLeg"), (_s + "Foot", _s + "Leg"), (_s + "ToeBase", _s + "Foot"),
             (_s + "Toe_End", _s + "ToeBase")]
PARENT = dict(TREE)
NEXT = {"Hips": "Spine", "Spine": "Spine1", "Spine1": "Spine2", "Spine2": "Neck", "Neck": "Head", "Head": "HeadTop_End"}
for _s in ("Left", "Right"):
    NEXT.update({_s + "Shoulder": _s + "Arm", _s + "Arm": _s + "ForeArm", _s + "ForeArm": _s + "Hand", _s + "Hand": _s + "HandMiddle1",
                 _s + "UpLeg": _s + "Leg", _s + "Leg": _s + "Foot", _s + "Foot": _s + "ToeBase", _s + "ToeBase": _s + "Toe_End"})
    for _f in FINGERS:
        NEXT.update({"%sHand%s%d" % (_s, _f, _i): "%sHand%s%d" % (_s, _f, _i + 1) for _i in (1, 2, 3)})


# --- reading the model -----------------------------------------------------------------------------

class Model:
    """Every piece in one list of points, already at its final size and place."""

    def __init__(self, cid):
        man = json.load(open(os.path.join(ROOT, "pipeline", cid, "manifest.json")))
        prep = json.load(open(os.path.join(ROOT, "pipeline", cid, "work", cid + "_prep.prep.json")))
        pc.import_model(os.path.join(ROOT, man["source"]))
        self.objs = pc.mesh_pieces()
        fit = Matrix.Translation(-Vector(prep["shift"])) @ Matrix.Scale(prep["scale"], 4)
        v, t, p, n = [], [], [], 0
        for i, o in enumerate(self.objs):
            world = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = Matrix.Identity(4)
            for m in list(o.modifiers):
                o.modifiers.remove(m)
            o.vertex_groups.clear()
            o.data.transform(fit @ world)
            c = np.zeros(len(o.data.vertices) * 3)
            o.data.vertices.foreach_get("co", c)
            c = c.reshape(-1, 3)
            o.data.calc_loop_triangles()
            tri = np.zeros(len(o.data.loop_triangles) * 3, int)
            o.data.loop_triangles.foreach_get("vertices", tri)
            v.append(c)
            t.append(tri.reshape(-1, 3) + n)
            p.append(np.full(len(c), i))
            n += len(c)
        for o in list(bpy.context.scene.objects):
            if o not in self.objs:
                bpy.data.objects.remove(o)
        self.v, self.t, self.piece = np.concatenate(v), np.concatenate(t), np.concatenate(p)
        self.start = np.concatenate([[0], np.cumsum([len(x) for x in v])])
        self.islands()

    def islands(self):
        """Loose parts of every piece (points at the same place count as joined), biggest first: self.island."""
        key = np.concatenate([np.round(self.v, 4), self.piece[:, None]], 1)
        _, ids = np.unique(key, axis=0, return_inverse=True)
        self.weld = ids.reshape(-1)
        label = np.arange(self.weld.max() + 1)
        a = self.weld[self.t]
        while True:
            low = label[a].min(1)
            new = label.copy()
            for k in range(3):
                np.minimum.at(new, a[:, k], low)
            new = new[new]
            if (new == label).all():
                break
            label = new
        root = label[self.weld]
        self.island = np.zeros(len(self.v), int)
        for i in range(len(self.objs)):
            at = self.piece == i
            names, inv, count = np.unique(root[at], return_inverse=True, return_counts=True)
            rank = np.empty(len(names), int)
            rank[np.argsort(-count, kind="stable")] = np.arange(len(names))
            self.island[at] = rank[inv.reshape(-1)]

    def move(self, at, to):
        self.v[at] = to
        set_points(self, self.v)

    def outward(self):
        """The direction each point faces."""
        a, b, c = (self.v[self.t[:, k]] for k in range(3))
        face = np.cross(b - a, c - a)
        out = np.zeros((self.weld.max() + 1, 3))
        for k in range(3):
            np.add.at(out, self.weld[self.t[:, k]], face)
        return (out / np.maximum(np.linalg.norm(out, axis=1), 1e-12)[:, None])[self.weld]

    def select(self, rule):
        at = np.isin(self.piece, rule["pieces"]) if "pieces" in rule else np.ones(len(self.v), bool)
        if "islands" in rule:
            at &= np.isin(self.island, rule["islands"])
        if "box" in rule:
            for k in range(3):
                lo, hi = rule["box"][0][k], rule["box"][1][k]
                if lo is not None:
                    at &= self.v[:, k] >= lo
                if hi is not None:
                    at &= self.v[:, k] <= hi
        return at


# --- skeleton --------------------------------------------------------------------------------------

def joints_of(recipe):
    j = {}
    for name, p in recipe["joints"].items():
        if any(name.endswith("Hand" + f) for f in FINGERS):
            for i, q in enumerate(p):
                j["%s%d" % (name, i + 1)] = np.array(q, float)
        else:
            j[name] = np.array(p, float)
    for name in [n for n in j if n.startswith("Left")]:
        j.setdefault("Right" + name[4:], j[name] * [-1, 1, 1])
    missing = [n for n, _ in TREE if n not in j]
    if missing:
        sys.exit("ERROR: rig.json has no joint for " + ", ".join(missing))
    return j


def resample(path, bones):
    path = np.array(path, float)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    at = np.linspace(0, s[-1], bones + 1)
    return np.stack([np.interp(at, s, path[:, k]) for k in range(3)], 1)


def chains_of(recipe):
    out = {}
    for name, c in recipe.get("chains", {}).items():
        out[name] = {"parent": c["parent"], "points": resample(c["path"], c["bones"]),
                     "bones": ["%s_%02d_JNT" % (name, i + 1) for i in range(c["bones"])]}
        out[name]["hang"] = resample(c["hang"], c["bones"]) if "hang" in c else out[name]["points"]
        if c.get("mirror"):
            other = c["mirror"]
            out[other] = {"parent": c["parent"].replace("Left", "Right"), "points": out[name]["points"] * [-1, 1, 1],
                          "hang": out[name]["hang"] * [-1, 1, 1],
                          "bones": ["%s_%02d_JNT" % (other, i + 1) for i in range(c["bones"])]}
    return out


# --- body weights: heat spreading through the solid body -------------------------------------------

def seg_dist(p, a, b):
    ab = b - a
    k = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
    return np.linalg.norm(p - (a + k[:, None] * ab), axis=1)


def surface_samples(v, t, step):
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    longest = np.max([np.linalg.norm(x, axis=1) for x in (b - a, c - b, a - c)], axis=0)
    n = np.maximum(1, np.ceil(longest / step).astype(int))
    out = []
    for k in np.unique(n):
        i, j = np.meshgrid(np.arange(k + 1), np.arange(k + 1), indexing="ij")
        ok = i + j <= k
        w = np.stack([i[ok], j[ok], k - i[ok] - j[ok]], 1) / k
        at = n == k
        out.append(np.einsum("sk,tkd->tsd", w, np.stack([a[at], b[at], c[at]], 1)).reshape(-1, 3))
    return np.concatenate(out)


def grow(g):
    out = g.copy()
    for ax in range(3):
        a, b = [slice(None)] * 3, [slice(None)] * 3
        a[ax], b[ax] = slice(1, None), slice(None, -1)
        out[tuple(a)] |= g[tuple(b)]
        out[tuple(b)] |= g[tuple(a)]
    return out


def body_solid(v, t):
    """Middle points of the filled body voxels, and for each one its 6 neighbours (-1 = none)."""
    pts = surface_samples(v, t, VOXEL * 0.7)
    lo = pts.min(0) - 3 * VOXEL
    dims = np.ceil((pts.max(0) + 3 * VOXEL - lo) / VOXEL).astype(int) + 1
    shell = np.zeros(dims, bool)
    shell[tuple(((pts - lo) / VOXEL).astype(int).T)] = True
    thick = grow(shell)
    outside = np.zeros(dims, bool)
    outside[0], outside[-1], outside[:, 0], outside[:, -1], outside[:, :, 0], outside[:, :, -1] = (True,) * 6
    count = 0
    while True:
        outside = grow(outside) & ~thick
        now = int(outside.sum())
        if now == count:
            break
        count = now
    solid = ~grow(outside) | shell   # the thickening is taken off again, so an arm close to the side does not stick to it
    solid[[0, -1]] = solid[:, [0, -1]] = solid[:, :, [0, -1]] = False
    ids = np.full(dims, -1)
    ids[solid] = np.arange(int(solid.sum()))
    at = np.argwhere(solid)
    near = np.full((len(at), 6), -1)
    for ax in range(3):
        for s, d in enumerate((-1, 1)):
            q = at.copy()
            q[:, ax] += d
            near[:, ax * 2 + s] = ids[tuple(q.T)]
    return lo + (at + 0.5) * VOXEL, near


def heat_weights(pos, near, segs, names, spread, pull, cuts):
    """Every voxel is warmed by its nearest bone; the warmth spreads through the body, never through the air."""
    for c in cuts:
        ax = "xyz".index(c["axis"])
        here = np.ones(len(pos), bool)
        if "below" in c:
            here &= pos[:, 2] < c["below"]
        if "above" in c:
            here &= pos[:, 2] > c["above"]
        for lohi, col in ((-1, ax * 2), (1, ax * 2 + 1)):
            other = pos[:, ax] + lohi * VOXEL
            cross = here & ((pos[:, ax] < c["at"]) != (other < c["at"]))
            near[cross, col] = -1
    d = np.stack([np.min([seg_dist(pos, a, b) for a, b in segs[n]], axis=0) * pull.get(n, 1.0) for n in names], 1)
    best = d.argmin(1)
    dist = np.maximum(d.min(1), VOXEL * 0.5)
    heat = (VOXEL / dist) ** 2 / spread
    p = np.zeros((len(pos), len(names)))
    p[np.arange(len(pos)), best] = 1
    has = near >= 0
    diag = has.sum(1) + heat
    rhs = p * heat[:, None]

    def apply(x):
        y = x * diag[:, None]
        for k in range(6):
            y[has[:, k]] -= x[near[has[:, k], k]]
        return y
    x = p.copy()
    r = rhs - apply(x)
    z = r / diag[:, None]
    q = z.copy()
    rz = (r * z).sum(0)
    for _ in range(400):
        aq = apply(q)
        a = rz / np.maximum((q * aq).sum(0), 1e-30)
        x += a * q
        r -= a * aq
        if np.abs(r).max() < 1e-5:
            break
        z = r / diag[:, None]
        new = (r * z).sum(0)
        q = z + new / np.maximum(rz, 1e-30) * q
        rz = new
    x = np.clip(x, 0, None)
    return x / x.sum(1, keepdims=True)


def nearest_mix(src, values, at, k=6):
    tree = KDTree(len(src))
    for i, p in enumerate(src):
        tree.insert(p, i)
    tree.balance()
    out = np.zeros((len(at), values.shape[1]))
    for i, p in enumerate(at):
        hit = tree.find_n(p, k)
        w = np.array([1.0 / (h[2] + 0.001) ** 2 for h in hit])
        out[i] = (values[[h[1] for h in hit]] * w[:, None]).sum(0) / w.sum()
    return out


def along(points, p):
    """Distance from p to the line through `points`, and how far along it (in bones, may go below 0 at the top)."""
    best = np.full(len(p), np.inf)
    where = np.zeros(len(p))
    for i in range(len(points) - 1):
        a, ab = points[i], points[i + 1] - points[i]
        k = ((p - a) @ ab) / (ab @ ab)
        k = np.clip(k, -1.0 if i == 0 else 0, 1)
        d = np.linalg.norm(p - (a + k[:, None] * ab), axis=1)
        near = d < best - 1e-9
        best[near], where[near] = d[near], i + k[near]
    return best, where


def chain_share(where, count):
    """Shares of [parent, bone 1 .. bone n]: a joint is half and half, the middle of a bone belongs to it alone."""
    out = np.zeros((len(where), count + 1))
    u = np.clip(where + 0.5, 0, count)       # 0 = all parent, i = middle of bone i
    i = np.minimum(np.floor(u).astype(int), count - 1)
    f = u - i
    rows = np.arange(len(where))
    out[rows, i] += 1 - f
    out[rows, i + 1] += f
    return out


def finger_pass(w, v, col, j):
    """Splits what the hand moves over the fingers. Every point follows its nearest finger."""
    for side in ("Left", "Right"):
        hand = col[side + "Hand"]
        at = np.flatnonzero(w[:, hand] > 0.02)
        if not len(at):
            continue
        p = v[at]
        d, s = zip(*[along(np.array([j["%sHand%s%d" % (side, f, i)] for i in (1, 2, 3, 4)]), p) for f in FINGERS])
        d, s = np.array(d), np.array(s)
        # behind the knuckles the distance to a finger's line means nothing: the palm stays with the hand there
        best = d.argmin(0)
        for k, f in enumerate(FINGERS):
            mine = best == k
            share = chain_share(s[k][mine], 3)
            rows = at[mine]
            have = w[rows, hand].copy()
            w[rows, hand] = have * share[:, 0]
            for i in (1, 2, 3):
                w[rows, col["%sHand%s%d" % (side, f, i)]] += have * share[:, i]


def smooth(w, at, m, rounds, amount=0.5):
    """Evens out the weights along the surface, only inside the selected points."""
    ids = m.weld
    n = ids.max() + 1
    inside = np.zeros(n, bool)
    inside[ids[at]] = True
    a = ids[m.t]
    e = np.concatenate([a[:, [0, 1]], a[:, [1, 2]], a[:, [2, 0]]])
    e = np.concatenate([e, e[:, ::-1]])
    e = np.unique(e[inside[e].all(1) & (e[:, 0] != e[:, 1])], axis=0)
    count = np.bincount(e[:, 0], minlength=n)[:, None]
    x = np.zeros((n, w.shape[1]))
    x[ids[at]] = w[at]
    cols = np.flatnonzero(x.any(0))
    y = x[:, cols]
    for _ in range(rounds):
        s = np.stack([np.bincount(e[:, 0], y[e[:, 1], c], minlength=n) for c in range(y.shape[1])], 1)
        y = np.where(count > 0, (1 - amount) * y + amount * s / np.maximum(count, 1), y)
    x[:, cols] = y
    w[at] = x[ids[at]]


def build_weights(m, recipe, j, chains):
    bones = [n for n, _ in TREE] + [b for c in chains.values() for b in c["bones"]]
    col = {b: i for i, b in enumerate(bones)}
    segs = {}
    for n in NEXT:
        if "Hand" in n and not n.endswith("Hand"):
            continue
        segs[n] = [(j[n], j[NEXT[n]])]
    for s in ("Left", "Right"):
        segs["Hips"].append((j["Hips"], j["Hips"] + 0.7 * (j[s + "UpLeg"] - j["Hips"])))
        segs[s + "Hand"] += [(j[s + "Hand"], j[s + "Hand" + f + "4"]) for f in FINGERS]
    names = list(segs)
    body = np.isin(m.piece, recipe["body_pieces"])
    tris = m.t[body[m.t[:, 0]]]
    pos, near = body_solid(m.v, tris)
    print("SOLID %d voxels" % len(pos))
    vox = heat_weights(pos, near, segs, names, recipe.get("spread", 1.0), recipe.get("bone_pull", {}), recipe.get("cuts", []))
    w = np.zeros((len(m.v), len(bones)))
    w[:, [col[n] for n in names]] = nearest_mix(pos, vox, m.v)
    everyone = np.ones(len(m.v), bool)
    smooth(w, everyone, m, recipe.get("smooth", 3))
    finger_pass(w, m.v, col, j)
    smooth(w, w[:, [i for b, i in col.items() if "Hand" in b]].sum(1) > 0.5, m, 1)
    base = w.copy()
    for rule in recipe.get("rules", []):
        at = np.flatnonzero(m.select(rule))
        if not len(at):
            sys.exit("ERROR: this rule selects no points: %s" % json.dumps(rule))
        p = m.v[at]
        if "bone" in rule:
            w[at] = 0
            w[at, col[rule["bone"]]] = 1
        elif "body" in rule:
            w[at] = 0
            for b, share in rule["body"].items():
                w[at, col[b]] = share
        elif "chains" in rule:
            w[at] = 0
            cs = [chains[c] for c in rule["chains"]]
            d, s = zip(*[along(c["points"], p) for c in cs])
            d, s = np.array(d), np.array(s)
            order = np.argsort(d, axis=0)
            pair = order[:2]
            share = np.zeros_like(d)
            rows = np.arange(len(at))
            if len(cs) == 1:
                share[0] = 1
            else:  # the two nearest chains share a point, by how close each is
                d0, d1 = d[pair[0], rows], d[pair[1], rows]
                share[pair[0], rows] = d1 / np.maximum(d0 + d1, 1e-9)
                share[pair[1], rows] = d0 / np.maximum(d0 + d1, 1e-9)
            for c, sh, wh in zip(cs, share, s):
                part = chain_share(wh, len(c["bones"])) * sh[:, None]
                if rule.get("top") == "body":   # sewn on: above the chain it moves exactly like the body under it
                    w[at] += base[at] * part[:, :1]
                else:
                    w[at, col[c["parent"]]] += part[:, 0]
                for i, b in enumerate(c["bones"]):
                    w[at, col[b]] += part[:, i + 1]
        elif "like" in rule:
            src = np.flatnonzero(np.isin(m.piece, rule["like"]))
            share = 1.0
            if rule.get("fade"):
                share = np.clip((p[:, 2] - rule["box"][0][2]) / rule["fade"], 0, 1)[:, None]
            w[at] = (1 - share) * w[at] + share * nearest_mix(m.v[src], w[src], p)
            if rule.get("inset"):
                m.move(at, p - m.outward()[at] * rule["inset"] * share)
        else:
            w[at] = base[at]
            for a, b in rule.get("replace", {}).items():
                w[at, col[b]] += w[at, col[a]]
                w[at, col[a]] = 0
            if rule.get("stiff"):
                part = m.piece[at] * 10000 + m.island[at]
                for k in np.unique(part):
                    w[at[part == k]] = w[at[part == k]].mean(0)
        if rule.get("smooth"):
            pick = np.zeros(len(m.v), bool)
            pick[at] = True
            smooth(w, pick, m, rule["smooth"])
    # at most four bones per point, the game's limit
    small = np.sort(w, axis=1)[:, -4][:, None]
    w[w < small] = 0
    w[w < 0.01] = 0
    return bones, w / w.sum(1, keepdims=True)


# --- pose at rest ----------------------------------------------------------------------------------

def read_glb(path):
    data = open(path, "rb").read()
    n = struct.unpack("<I", data[12:16])[0]
    return json.loads(data[20:20 + n]), data[20 + n:]


def node_worlds(g):
    out = {}

    def walk(i, up):
        n = g["nodes"][i]
        if "matrix" in n:
            local = Matrix([n["matrix"][k::4] for k in range(4)])
        else:
            x, y, z, r = n.get("rotation", (0, 0, 0, 1))
            local = Matrix.LocRotScale(Vector(n.get("translation", (0, 0, 0))), Quaternion((r, x, y, z)), Vector(n.get("scale") or (1, 1, 1)))
        out[i] = up @ local
        for c in n.get("children", []):
            walk(c, out[i])
    for i in g["scenes"][g.get("scene", 0)]["nodes"]:
        walk(i, Matrix.Identity(4))
    return out


def template_joints(path):
    """Joint places of the template's pose at rest, in Blender axes."""
    g, _ = read_glb(os.path.join(ROOT, path))
    w = node_worlds(g)
    return {n["name"][len(PREFIX):]: TO_GLTF.T @ np.array(w[i].translation) for i, n in enumerate(g["nodes"])
            if n.get("name", "").startswith(PREFIX)}


def turn(a, b):
    return np.array(Vector(a).normalized().rotation_difference(Vector(b).normalized()).to_matrix())


def frame(a, b):
    x = a / np.linalg.norm(a)
    z = np.cross(a, b)
    z /= np.linalg.norm(z)
    return np.stack([x, np.cross(z, x), z], 1)


def rest_turns(j, tpl):
    """For every bone the turn (3x3) from the modelled pose to the template's pose at rest."""
    r = {n: np.eye(3) for n, _ in TREE}

    def d(who, a, b):
        return who[b] - who[a]
    for s in ("Left", "Right"):
        for up, low in ((s + "Arm", s + "ForeArm"), (s + "UpLeg", s + "Leg")):
            r[up] = turn(d(j, up, NEXT[up]), d(tpl, up, NEXT[up]))
            r[low] = turn(r[up] @ d(j, low, NEXT[low]), d(tpl, low, NEXT[low])) @ r[up]
        hand, a, b = s + "Hand", s + "HandIndex1", s + "HandPinky1"
        want = frame(d(tpl, hand, s + "HandMiddle1"), d(tpl, a, b)) @ frame(d(j, hand, s + "HandMiddle1"), d(j, a, b)).T
        # what is left over is a twist of the lower arm: half of it goes into the arm, so the wrist does not take it all
        left = Matrix(want @ r[s + "ForeArm"].T).to_quaternion()
        axis = Vector(d(tpl, s + "ForeArm", hand)).normalized()
        twist = 2 * math.atan2(Vector((left.x, left.y, left.z)).dot(axis), left.w)
        twist = (twist + math.pi) % (2 * math.pi) - math.pi
        print("REST %s hand twist against the arm: %.0f degrees" % (s, math.degrees(twist)))
        r[s + "ForeArm"] = np.array(Matrix.Rotation(twist / 2, 3, axis)) @ r[s + "ForeArm"]
        r[hand] = want
        for f in FINGERS:
            up = want
            for i in (1, 2, 3):
                n = "%s%s%d" % (hand, f, i)
                up = turn(up @ d(j, n, NEXT[n]), d(tpl, n, NEXT[n])) @ up
                r[n] = up
            r["%s%s4" % (hand, f)] = up
        a, b = d(j, s + "Foot", s + "ToeBase"), d(tpl, s + "Foot", s + "ToeBase")
        yaw = math.atan2(a[0] * b[1] - a[1] * b[0], a[0] * b[0] + a[1] * b[1])
        r[s + "Foot"] = r[s + "ToeBase"] = r[s + "Toe_End"] = np.array(Matrix.Rotation(yaw, 3, "Z"))
    return r


def forward(j, chains, turns, extra=None):
    """World matrix (4x4, in place of the modelled pose) of every bone. extra: bone -> turn applied on top, passed to its children."""
    extra = extra or {}
    out, acc = {}, {}
    order = [(n, p, j[n]) for n, p in TREE]
    droop = {}
    for c in chains.values():
        up = c["parent"]
        for i, (b, p) in enumerate(zip(c["bones"], c["points"])):
            order.append((b, up, p))
            up = b
            droop[b] = turn(c["points"][i + 1] - p, c["hang"][i + 1] - c["hang"][i])
    for n, p, at in order:
        up = acc.get(p, np.eye(3))
        acc[n] = up @ extra.get(n, np.eye(3))
        rest = turns[n] if n in turns else turns_of(p, turns, chains)
        rot = acc[n] @ rest @ droop.get(n, np.eye(3))
        head = at if p is None else (out[p] @ np.append(at, 1))[:3]
        mat = np.eye(4)
        mat[:3, :3] = rot
        mat[:3, 3] = head - rot @ at
        out[n] = mat
    return out


def turns_of(bone, turns, chains):
    while bone not in turns:
        name = bone.rsplit("_", 2)[0]
        bone = chains[name]["parent"]
    return turns[bone]


# --- writing ---------------------------------------------------------------------------------------

def add_armature(m, bones, w, j, chains):
    data = bpy.data.armatures.new("Armature")
    arm = bpy.data.objects.new("Armature", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    made = {}

    def bone(name, label, head, tail, parent):
        b = data.edit_bones.new(label)
        b.head, b.tail = Vector(head), Vector(tail)
        if parent:
            b.parent = made[parent]
        made[name] = b
    for n, p in TREE:
        if n in NEXT:
            tail = j[NEXT[n]]
        else:
            step = j[n] - j[p]
            tail = j[n] + step / np.linalg.norm(step) * 0.02
        bone(n, PREFIX + n, j[n], tail, p)
    for c in chains.values():
        up = c["parent"]
        for i, b in enumerate(c["bones"]):
            bone(b, b, c["points"][i], c["points"][i + 1], up)
            up = b
    bpy.ops.object.mode_set(mode="OBJECT")
    for i, o in enumerate(m.objs):
        part = w[m.start[i]:m.start[i + 1]]
        for k in np.flatnonzero(part.any(0)):
            g = o.vertex_groups.new(name=bones[k] if bones[k].endswith("_JNT") else PREFIX + bones[k])
            col = part[:, k]
            for vi in np.flatnonzero(col):
                g.add([int(vi)], float(col[vi]), "REPLACE")
        o.parent = arm
        o.modifiers.new("Armature", "ARMATURE").object = arm
    return arm


def write_rest(path, worlds):
    """Moves the bones of the written .glb to the pose at rest. The bind (how the surface hangs on them) stays."""
    g, tail = read_glb(path)
    now = node_worlds(g)
    parent = {c: i for i, n in enumerate(g["nodes"]) for c in n.get("children", [])}
    t = Matrix([list(r) + [0] for r in TO_GLTF] + [[0, 0, 0, 1]])
    new = {}
    for i in g["skins"][0]["joints"]:
        n = g["nodes"][i]["name"]
        n = n[len(PREFIX):] if n.startswith(PREFIX) else n
        new[i] = t @ Matrix(worlds[n]) @ t.inverted() @ now[i]
    for i, w in new.items():
        up = new.get(parent.get(i), now.get(parent.get(i), Matrix.Identity(4)))
        loc, rot, _ = (up.inverted() @ w).decompose()
        node = g["nodes"][i]
        for k in ("matrix", "scale"):
            node.pop(k, None)
        node["translation"] = list(loc)
        node["rotation"] = [rot.x, rot.y, rot.z, rot.w]
    text = json.dumps(g, separators=(",", ":"), ensure_ascii=False).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 20 + len(text) + len(tail)) + struct.pack("<I4s", len(text), b"JSON") + text + tail)


# --- pictures --------------------------------------------------------------------------------------

class Camera:
    def __init__(self, size=(360, 480)):
        sc = bpy.context.scene
        sc.render.engine = "BLENDER_WORKBENCH"
        sc.display.shading.light = "STUDIO"
        sc.display.shading.color_type = "TEXTURE"
        sc.render.resolution_x, sc.render.resolution_y = size
        self.size = size
        self.cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        self.cam.data.type = "ORTHO"
        sc.collection.objects.link(self.cam)
        sc.camera = self.cam
        self.tmp = os.path.join(bpy.app.tempdir, "shot.png")

    def shot(self, middle, scale, degrees, tilt=0):
        a, b = math.radians(degrees), math.radians(tilt)
        off = Vector((math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b)))
        self.cam.location = Vector(middle) + off * 20
        self.cam.rotation_euler = (math.pi / 2 - b, 0, a)
        self.cam.data.ortho_scale = scale
        bpy.context.scene.render.filepath = self.tmp
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(self.tmp, check_existing=False)
        px = np.array(im.pixels[:]).reshape(self.size[1], self.size[0], 4)[::-1]
        bpy.data.images.remove(im)
        px = np.clip(px[:, :, :3], 0, 1) ** 0.7 * px[:, :, 3:] + 0.55 * (1 - px[:, :, 3:])
        px = np.concatenate([px, np.ones(px.shape[:2] + (1,))], 2)
        px[:, -1] = px[-1] = [1, 0, 0, 1]
        return px


def save_sheet(rows, path):
    a = np.concatenate([np.concatenate(r, 1) for r in rows], 0)
    im = bpy.data.images.new("sheet", a.shape[1], a.shape[0])
    im.pixels = a[::-1].ravel()
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)
    print("SHEET " + path)


def set_points(m, v):
    for i, o in enumerate(m.objs):
        o.data.vertices.foreach_set("co", v[m.start[i]:m.start[i + 1]].ravel())
        o.data.update()


def rx(deg):
    return np.array(Matrix.Rotation(math.radians(deg), 3, "X"))


def ry(deg):
    return np.array(Matrix.Rotation(math.radians(deg), 3, "Y"))


def rz(deg):
    return np.array(Matrix.Rotation(math.radians(deg), 3, "Z"))


def test_poses():
    """Bone turns in her own axes, counted from the T-pose. x turns forward and back, y sideways, z around."""
    both = {}
    down = {"LeftArm": ry(45), "RightArm": ry(-45)}
    crouch = {"LeftUpLeg": rx(-105), "RightUpLeg": rx(-85), "LeftLeg": rx(125), "RightLeg": rx(120), "Spine": rx(20)}
    return {
        "t": both,
        "down": down,
        "up": {"LeftShoulder": ry(-20), "RightShoulder": ry(20), "LeftArm": ry(-90), "RightArm": ry(90)},
        "punch": {"LeftArm": rz(-80), "LeftForeArm": rz(-60), "RightArm": rz(75) @ ry(-10), "RightHand": rx(80), "LeftHand": rx(-80),
                  "Spine1": rz(-25)},
        "crouch": dict(down, **crouch),
        "kick": dict(down, LeftUpLeg=rx(-80), RightUpLeg=rx(25), RightLeg=rx(30), Spine=rx(-15)),
    }


def pose_sheets(m, bones, w, j, chains, turns, out):
    cam = Camera()
    lo, hi = m.v[np.isin(m.piece, m.near)].min(0), m.v[np.isin(m.piece, m.near)].max(0)
    close = []
    middle = [0, 0, (lo[2] + hi[2]) / 2]
    rows = [[cam.shot(middle, 2.3, a) for a in (0, 45, 90, 180, 225)]]
    for name, extra in test_poses().items():
        mats = forward(j, chains, turns, extra)
        stack = np.stack([mats[b] for b in bones])
        v = np.einsum("vb,bij,vj->vi", w, stack[:, :3, :], np.concatenate([m.v, np.ones((len(m.v), 1))], 1), optimize=True)
        drop = v[m.lowest].min(0)[2] if name == "crouch" else 0
        v[:, 2] -= drop
        set_points(m, v)
        if name != "t":
            hips, chest = mats["Hips"], mats["Spine2"]
            hips, chest = [(q @ np.append(m.joints[n], 1))[:3] - [0, 0, drop] for q, n in ((hips, "Hips"), (chest, "Spine2"))]
            close.append([cam.shot(chest, 0.75, 0), cam.shot(chest, 0.75, 50), cam.shot(hips, 0.9, 0), cam.shot(hips, 0.9, 50),
                          cam.shot(hips, 0.9, 130)])
        rows.append([cam.shot(middle, 2.3, a) for a in (0, 45, 90, 180, 225)])
    set_points(m, m.v)
    save_sheet(rows[:4], os.path.join(out, "poses_1.png"))
    save_sheet(rows[4:], os.path.join(out, "poses_2.png"))
    save_sheet(close, os.path.join(out, "close.png"))


def measure(m, recipe):
    """Pictures of every piece, and the middle of the body's cross-sections."""
    print("PIECES (index, points, loose parts, low corner, high corner)")
    for i in range(len(m.objs)):
        p = m.v[m.piece == i]
        print("PIECE %2d %5d %3d %s %s" % (i, len(p), m.island[m.piece == i].max() + 1, np.round(p.min(0), 3), np.round(p.max(0), 3)))
    body = np.isin(m.piece, recipe.get("body_pieces", range(len(m.objs))))
    pts = surface_samples(m.v, m.t[body[m.t[:, 0]]], 0.006)
    for z in np.arange(0.02, 1.8, 0.04):
        s = pts[(np.abs(pts[:, 2] - z) < 0.006)]
        if not len(s):
            continue
        x = np.sort(np.unique(np.round(s[:, 0], 2)))
        runs = np.split(x, np.flatnonzero(np.diff(x) > 0.015) + 1)
        parts = []
        for r in runs:
            q = s[(s[:, 0] >= r[0] - 0.005) & (s[:, 0] <= r[-1] + 0.005)]
            parts.append("x %.3f..%.3f y %.3f..%.3f" % (r[0], r[-1], q[:, 1].min(), q[:, 1].max()))
        print("SLICE z %.2f  %s" % (z, " | ".join(parts)))


def hide(m, rule):
    """Takes out the faces of skin that cloth covers. The points stay, so every number in the lists stays right."""
    cover = m.t[np.isin(m.piece[m.t[:, 0]], rule["under"])]
    tree = BVHTree.FromPolygons(m.v.tolist(), cover.tolist())
    out = m.outward()
    under = np.zeros(len(m.v), bool)
    for i in np.flatnonzero(m.select(rule)):
        under[i] = tree.ray_cast(Vector(m.v[i] - out[i] * 0.002), Vector(out[i]), rule.get("within", 0.04))[0] is not None
    a = m.weld[m.t]
    keep = np.zeros(m.weld.max() + 1, bool)
    keep[m.weld[~under]] = True
    for _ in range(rule.get("rings", 1)):
        keep[a[keep[a].any(1)]] = True
    gone = 0
    for i in rule["pieces"]:
        mesh = m.objs[i].data
        bm = bmesh.new()
        bm.from_mesh(mesh)
        faces = [f for f in bm.faces if not any(keep[m.weld[m.start[i] + v.index]] for v in f.verts)]
        gone += len(faces)
        bmesh.ops.delete(bm, geom=faces, context="FACES_ONLY")
        bm.to_mesh(mesh)
        bm.free()
    print("HIDE %d faces under the cloth" % gone)


def main():
    args = pc.script_args(__doc__)
    cid = args[0]
    recipe = json.load(open(os.path.join(ROOT, "pipeline", cid, "rig.json")))
    m = Model(cid)
    m.near = recipe["body_pieces"]
    if "--measure" in args:
        return measure(m, recipe)
    j, chains = joints_of(recipe), chains_of(recipe)
    for k in recipe.get("shrink", []):
        at, about = m.select(k), np.array(k["about"])
        m.move(at, about + (m.v[at] - about) * k["by"])
    if recipe.get("drop_pieces"):
        for i in recipe["drop_pieces"]:
            m.objs[i].hide_render = True
    for i, rgb in recipe.get("colours", {}).items():
        for slot in m.objs[int(i)].material_slots:
            mat = slot.material.copy()
            mat.diffuse_color = (*rgb, 1)
            mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*rgb, 1)
            slot.material = mat
    bones, w = build_weights(m, recipe, j, chains)
    for rule in recipe.get("hide", []):
        hide(m, rule)
    m.joints = j
    m.lowest = np.isin(m.piece, m.near)
    turns = rest_turns(j, template_joints(recipe.get("template", TEMPLATE)))
    if "--sheet" in args:
        out = args[args.index("--sheet") + 1]
        os.makedirs(out, exist_ok=True)
        pose_sheets(m, bones, w, j, chains, turns, out)
    if "--no-export" in args:
        return
    arm = add_armature(m, bones, w, j, chains)
    for i, o in enumerate(m.objs):
        if str(i) in recipe.get("names", {}):
            o.name = o.data.name = recipe["names"][str(i)]
    for i in recipe.get("drop_pieces", []):
        bpy.data.objects.remove(m.objs[i])
    for o in bpy.context.scene.objects:
        o.select_set(o.type in ("MESH", "ARMATURE"))
    out = os.path.join(ROOT, "pipeline", cid, "work", cid + "_rigged.glb")
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_animations=False, export_morph=False,
                              export_yup=True, export_apply=False, export_skins=True)
    write_rest(out, forward(j, chains, turns))
    print("WROTE %s: %d bones, %d points, %d chains" % (os.path.relpath(out, ROOT), len(bones), len(m.v), len(chains)))


main()
