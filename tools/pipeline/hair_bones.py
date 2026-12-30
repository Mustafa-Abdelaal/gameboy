"""Give hair (or loose cloth made of separate strips) that has no bones its own bone chains and weights.

    HEAVY_POOL=wsl tools/heavy.sh tools/blender/run_blender.sh tools/pipeline/hair_bones.py <id> [--look <picture.png>] [--undo] [--dry] [--config <other.json>]

Reads pipeline/<id>/hair_bones.json (see Kenshiro's; every hero fact is there) and changes assets/characters/<id>/<id>.glb.
Hair that is one closed lump instead of loose strips: give the piece a "ball" (see plan_lump).
How it works: every loose strip of the piece is a strand with a root end and a tip end. Strands that lie together share one chain:
two swinging bones and an end point, named <group><letter>_00_JNT, _01_JNT, _02_JNT, all children of "parent". A strand's root keeps
the weights it had; towards the tip the chain takes over smoothly.
The body cannot change: the new bones, weights and arrays are only added at the END of the file, and the file remembers what was
there before. So running it again starts from the original model, and --undo gives that model back, byte for byte the same data.
Then: write the swing numbers in pipeline/<id>/cloth.json and run
    python3 -I tools/pipeline/cloth_setup.py <id> --bones pipeline/<id>/work/bones.json
Runs inside Blender because its Python has numpy and it draws the --look picture. Page: docs/pipeline/hair-bones.md
"""
import json
import os
import sys
import tempfile

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "blender"))
from style_fit_blender import Glb, unit  # noqa: E402

LISTS = ("nodes", "accessors", "bufferViews")
NOTE = "hair_bones"  # the name of our note in the file's asset.extras
CALM = 400.0  # spring stiffness for each metre of bone that kept Kenshiro's hair in shape during his attacks
LOOK_TURN = 22.0  # degrees each bone turns in the test pose of the picture
SMALL = 0.02  # a neck or chest weight under this may be dropped to make room for the hair bones
DEFAULTS = {"fixed": 0.25, "strength": 1.0, "reach_back": 0.0, "flow": None, "alone": False, "shortest": 0.0}
# fixed: the share of a strand from its root that never swings. strength: how much the tip follows (1 = all of it).
# reach_back: metres the first bone starts under the root (longer bones swing calmer). shortest: no bone shorter than this.
# flow: the way this hair points, root to tip (null: the end nearer to the scalp is the root). alone: shares no chain with other groups.


def smooth(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# --- undo ----------------------------------------------------------------------------------------

def undo(glb):
    """Takes away everything an earlier run added. Returns True when there was something."""
    note = glb.g["asset"].get("extras", {}).pop(NOTE, None)
    if note is None:
        return False
    if not glb.g["asset"]["extras"]:
        del glb.g["asset"]["extras"]
    for name in LISTS:
        del glb.g[name][note["count"][name]:]
    del glb.bin[note["bytes"]:]
    skin = glb.g["skins"][0]
    del skin["joints"][note["joints"]:]
    skin["inverseBindMatrices"] = note["inverse_binds"]
    for mesh, prim, joints, weights in note["prims"]:
        attributes = glb.g["meshes"][mesh]["primitives"][prim]["attributes"]
        attributes["JOINTS_0"], attributes["WEIGHTS_0"] = joints, weights
    for node, children in note["children"]:
        if children is None:
            glb.g["nodes"][node].pop("children", None)
        else:
            glb.g["nodes"][node]["children"] = children
    glb.g["buffers"][0]["byteLength"] = note["bytes"]
    return True


# --- strands -------------------------------------------------------------------------------------

def strands_of(pos, tris):
    """For every corner the number of its loose strip (corners at the same place count as one)."""
    place = np.unique(np.round(pos / 1e-5).astype(np.int64), axis=0, return_inverse=True)[1].reshape(-1)
    up = np.arange(place.max() + 1)

    def top(a):
        while up[a] != a:
            up[a] = up[up[a]]
            a = up[a]
        return a
    for a, b, c in place[tris]:
        r = top(a)
        up[top(b)] = r
        up[top(c)] = r
    return np.unique(np.array([top(i) for i in range(len(up))])[place], return_inverse=True)[1].reshape(-1)


def read_strand(points, flow, scalp):
    """(t of every point: 0 root, 1 tip; root, middle and tip place; does the scalp agree with the flow)."""
    middle = points.mean(0)
    axis = np.linalg.svd(points - middle, full_matrices=False)[2][0]
    along = (points - middle) @ axis
    lo, hi = along.min(), along.max()
    t = (along - lo) / max(hi - lo, 1e-9)
    ends = [points[t < 0.2].mean(0), points[t > 0.8].mean(0)]
    gap = [np.sqrt(((scalp - e) ** 2).sum(1).min()) for e in ends]
    by_scalp = gap[1] >= gap[0]  # the root is the end nearer to the head
    forward = by_scalp if flow is None else (ends[1] - ends[0]) @ flow > 0
    if not forward:
        t, ends = 1 - t, ends[::-1]
    mid = points[(t > 0.3) & (t < 0.7)]
    return t, ends[0], mid.mean(0) if len(mid) else (ends[0] + ends[1]) / 2, ends[1], bool(forward == by_scalp)


def cluster(features, count):
    """k-means that always starts the same way: from the strand furthest out, then the one furthest from the chosen ones."""
    chosen = [int(np.argmax(((features - features.mean(0)) ** 2).sum(1)))]
    while len(chosen) < count:
        near = np.min([((features - features[c]) ** 2).sum(1) for c in chosen], 0)
        chosen.append(int(np.argmax(near)))
    centres = features[chosen]
    for _ in range(60):
        label = np.argmin(((features[:, None] - centres[None]) ** 2).sum(2), 1)
        new = np.array([features[label == k].mean(0) if (label == k).any() else centres[k] for k in range(count)])
        if np.allclose(new, centres):
            break
        centres = new
    return label


def bone_matrix(at, along):
    """A bone at `at` whose own y axis points along the hair."""
    y = unit(along)
    x = unit(np.cross(y, [0.0, 0.0, 1.0] if abs(y[2]) < 0.9 else [1.0, 0.0, 0.0]))
    m = np.eye(4)
    m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = x, y, np.cross(x, y), at
    return m


def quaternion(r):
    """x, y, z, w of a rotation matrix."""
    w = np.sqrt(max(0.0, 1 + r[0, 0] + r[1, 1] + r[2, 2])) / 2
    if w > 0.1:
        return [(r[2, 1] - r[1, 2]) / (4 * w), (r[0, 2] - r[2, 0]) / (4 * w), (r[1, 0] - r[0, 1]) / (4 * w), w]
    i = int(np.argmax(np.diag(r)))
    j, k = (i + 1) % 3, (i + 2) % 3
    s = np.sqrt(max(1e-12, 1 + r[i, i] - r[j, j] - r[k, k])) * 2
    q = [0.0] * 4
    q[i], q[j], q[k], q[3] = s / 4, (r[j, i] + r[i, j]) / s, (r[k, i] + r[i, k]) / s, (r[k, j] - r[j, k]) / s
    return q


# --- one piece -----------------------------------------------------------------------------------

def find_mesh(glb, piece):
    for node, mesh in glb.mesh_nodes():
        if node["name"] == piece:
            return node, mesh
    sys.exit("STOP: no piece called %s" % piece)


def positions(glb, piece):
    return np.concatenate([glb.read(p["attributes"]["POSITION"]) for p in find_mesh(glb, piece)[1]["primitives"]]).astype(np.float64)


def plan_lump(pos, cfg):
    """Chains and shares for hair that is ONE closed lump with points (no loose strips). "ball" is [middle of the skull, inner
    radius, outer radius]: hair at the inner radius never swings, hair at the outer radius swings most. Neighbouring chains
    fade into each other, so the lump cannot tear."""
    g = dict(DEFAULTS, **cfg["groups"][0])
    middle, inner, outer = np.array(cfg["ball"][0], float), cfg["ball"][1], cfg["ball"][2]
    out = np.linalg.norm(pos - middle, axis=1)
    t = np.clip((out - inner) / (outer - inner), 0, 1)
    ends = np.where((t > 0.5) & np.all(pos >= g["box"][0], 1) & np.all(pos <= g["box"][1], 1))[0]
    if len(ends) < 10 * g["chains"]:
        sys.exit("STOP: only %d corners stick out of the ball; make its outer radius smaller" % len(ends))
    found = cluster(pos[ends], g["chains"])
    chains = []
    for k in range(g["chains"]):
        mine = ends[found == k]
        tip = pos[mine[np.argsort(-out[mine])[:max(3, len(mine) // 5)]]].mean(0)
        way = unit(pos[mine].mean(0) - middle)
        root = middle + way * inner - way * g["reach_back"]
        root = root + unit(root - tip) * max(0.0, 2 * g["shortest"] - np.linalg.norm(root - tip))
        chains.append({"group": g, "joints": [root, (root + tip) / 2, tip], "centre": pos[mine].mean(0), "strands": len(mine)})
    chains.sort(key=lambda c: c["joints"][2][0])
    for i, c in enumerate(chains):
        c["name"] = g["name"] + chr(ord("A") + i)
    far = np.stack([np.linalg.norm(pos - c["centre"], axis=1) for c in chains], 1)
    limit = np.sort(far, 1)[:, min(2, len(chains) - 1)][:, None]  # a chain fades out before it stops being one of the nearest two
    part = np.maximum(0, 1 - far / np.maximum(limit, 1e-9)) ** 2 + 1e-12
    part = np.where(part < 1e-9, 0, part)
    part /= np.maximum(part.sum(1, keepdims=True), 1e-9)
    inside = np.all(pos >= g["box"][0], 1) & np.all(pos <= g["box"][1], 1)
    take = smooth(g["fixed"], 1.0, t) * g["strength"] * inside
    second = smooth(0.45, 1.0, t)
    share = np.zeros((len(pos), 2 * len(chains)))
    share[:, 0::2] = part * (take * (1 - second))[:, None]
    share[:, 1::2] = part * (take * second)[:, None]
    print("one lump: %d of %d corners swing, %d chains" % ((take > 0).sum(), len(pos), len(chains)))
    return chains, share


def on_the_head(glb, prim, parent):
    """Which places in every corner's bone list are the head bone or a bone under it, and their weight together (0 to 1). The
    rest, often the neck at the back of the hair, must stay: a chain hangs on the head and would lift that hair off the neck."""
    nodes, joints = glb.g["nodes"], glb.g["skins"][0]["joints"]
    todo, below = [j for j in joints if nodes[j].get("name") == parent], set()
    if not todo:
        sys.exit("STOP: no bone called %s" % parent)
    while todo:
        n = todo.pop()
        below.add(n)
        todo += nodes[n].get("children", [])
    mine = np.array([j in below for j in joints])[glb.read(prim["attributes"]["JOINTS_0"]).astype(np.int64)]
    w = glb.read(prim["attributes"]["WEIGHTS_0"]).astype(np.float64)
    return mine, (w * mine).sum(1, keepdims=True) / np.maximum(w.sum(1, keepdims=True), 1e-9)


def plan_piece(glb, cfg, scalp):
    """Chains and new weights for one piece: lists that build() writes and look() draws."""
    node, mesh = find_mesh(glb, cfg["piece"])
    if len(mesh["primitives"]) != 1 and "surface" not in cfg:
        sys.exit("STOP: %s has %d surfaces; name one with \"surface\": 0, 1, ..." % (cfg["piece"], len(mesh["primitives"])))
    prim = mesh["primitives"][cfg.get("surface", 0)]
    pos = glb.read(prim["attributes"]["POSITION"]).astype(np.float64)
    tris = (glb.read(prim["indices"])[:, 0] if "indices" in prim else np.arange(len(pos))).reshape(-1, 3).astype(np.int64)
    if "ball" in cfg:
        chains, share = plan_lump(pos, cfg)
        share = share * on_the_head(glb, prim, cfg["parent"])[1]
        return {"node": node, "prim": prim, "pos": pos, "tris": tris, "chains": chains, "share": share, "parent": cfg["parent"]}
    label = strands_of(pos, tris)
    strands, chains = [], []
    groups = [dict(DEFAULTS, **g) for g in cfg["groups"]]
    for s in range(label.max() + 1):
        rows = np.where(label == s)[0]
        centre = pos[rows].mean(0)
        g = next((g for g in groups if np.all(centre >= g["box"][0]) and np.all(centre <= g["box"][1])), None)
        if g is None or not g["chains"]:
            continue
        flow = None if g["flow"] is None else np.array(g["flow"], float)
        t, root, mid, tip, agree = read_strand(pos[rows], flow, scalp)
        strands.append({"rows": rows, "group": g, "t": t, "root": root, "mid": mid, "tip": tip, "agree": agree})
    for g in groups:
        mine = [s for s in strands if s["group"] is g]
        if not g["chains"]:
            continue
        if len(mine) < g["chains"]:
            sys.exit("STOP: group %s has %d strands for %d chains; check its box" % (g["name"], len(mine), g["chains"]))
        found = cluster(np.array([(s["mid"] + s["tip"]) / 2 for s in mine]), g["chains"])
        order = sorted(range(g["chains"]), key=lambda k: float(np.mean([s["tip"][0] for s, f in zip(mine, found) if f == k])))
        for letter, k in enumerate(order):
            members = [s for s, f in zip(mine, found) if f == k]
            root, mid, tip = (np.mean([s[e] for s in members], 0) for e in ("root", "mid", "tip"))
            root = root + unit(root - mid) * g["reach_back"]
            root = root + unit(root - tip) * max(0.0, 2 * g["shortest"] - np.linalg.norm(root - tip))
            chains.append({"name": g["name"] + chr(ord("A") + letter), "group": g, "joints": [root, (root + tip) / 2 * 0.5 + mid * 0.5, tip],
                           "centre": np.mean([(s["mid"] + s["tip"]) / 2 for s in members], 0), "strands": len(members)})
        print("group %-10s %3d strands, %d chains; root end agrees with the scalp on %d%%" % (
            g["name"], len(mine), g["chains"], round(100 * np.mean([s["agree"] for s in mine]))))
    print("strands: %d of %d swing" % (len(strands), label.max() + 1))
    # how much of every corner each chain bone takes: columns 2k and 2k+1 are the two bones of chain k
    share = np.zeros((len(pos), 2 * len(chains)))
    for s in strands:
        near = [k for k, c in enumerate(chains) if (c["group"] is s["group"] if s["group"]["alone"] else not c["group"]["alone"])]
        far = np.array([np.linalg.norm((s["mid"] + s["tip"]) / 2 - chains[k]["centre"]) for k in near])
        best = np.argsort(far)[:2]
        mix = [(near[best[0]], 1.0)]
        if len(best) > 1:  # between two chains a strand follows both, so no seam opens
            second = 0.5 * float(smooth(0.5, 1.0, far[best[0]] / max(far[best[1]], 1e-9)))
            mix = [(near[best[0]], 1 - second), (near[best[1]], second)]
        g = s["group"]
        take = smooth(g["fixed"], 1.0, s["t"]) * g["strength"]
        outer = smooth(0.45, 1.0, s["t"])
        for k, part in mix:
            share[s["rows"], 2 * k] = take * part * (1 - outer)
            share[s["rows"], 2 * k + 1] = take * part * outer
    share *= on_the_head(glb, prim, cfg["parent"])[1]
    return {"node": node, "prim": prim, "pos": pos, "tris": tris, "chains": chains, "share": share, "parent": cfg["parent"]}


def add_bones(glb, plan):
    """The chains as new bones at the end of the skeleton; returns the joint number of every column of plan["share"]."""
    g, skin = glb.g, glb.g["skins"][0]
    names = [g["nodes"][j].get("name") for j in skin["joints"]]
    if plan["parent"] not in names:
        sys.exit("STOP: no bone called %s" % plan["parent"])
    parent = names.index(plan["parent"])
    binds = glb.read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(np.float64)
    new_binds, columns = [], []
    head = g["nodes"][skin["joints"][parent]]
    for chain in plan["chains"]:
        above, holder = np.linalg.inv(binds[parent]), head
        j = chain["joints"]
        for i in range(3):
            rest = bone_matrix(j[i], (j[i + 1] - j[i]) if i < 2 else (j[2] - j[1]))
            local = np.linalg.inv(above) @ rest
            name = "%s_%02d_JNT" % (chain["name"], i)
            if name in names:
                sys.exit("STOP: the model already has a bone called %s" % name)
            g["nodes"].append({"name": name, "translation": [float(v) for v in local[:3, 3]], "rotation": [float(v) for v in quaternion(local[:3, :3])]})
            index = len(g["nodes"]) - 1
            holder["children"] = holder.get("children", []) + [index]
            skin["joints"].append(index)
            new_binds.append(np.linalg.inv(rest))
            if i < 2:
                columns.append(len(skin["joints"]) - 1)
            above, holder = rest, g["nodes"][index]
    every = np.concatenate([binds, np.array(new_binds)])
    skin["inverseBindMatrices"] = glb.add(every.transpose(0, 2, 1).reshape(-1, 16).astype(np.float32), skin["inverseBindMatrices"])
    return np.array(columns)


def write_weights(glb, plan, columns):
    at = plan["prim"]["attributes"]
    old_j, old_w = glb.read(at["JOINTS_0"]).astype(np.int64), glb.read(at["WEIGHTS_0"]).astype(np.float64)
    old_w = old_w / np.maximum(old_w.sum(1, keepdims=True), 1e-9)
    on_head, head = on_the_head(glb, plan["prim"], plan["parent"])
    left = 1 - plan["share"].sum(1, keepdims=True) / np.maximum(head, 1e-9)
    joints = np.concatenate([old_j, np.broadcast_to(columns, plan["share"].shape)], 1)
    weights = np.concatenate([np.where(on_head, old_w * left, old_w), plan["share"]], 1)
    stay = np.concatenate([~on_head & (old_w > SMALL), np.zeros(plan["share"].shape, bool)], 1)
    best = np.argsort(-(weights + stay), 1, kind="stable")[:, :4]  # the game takes four bones a corner; neck and chest go first
    w = np.take_along_axis(weights, best, 1)
    fixed = np.take_along_axis(stay, best, 1)
    print("%s: the four-bone limit cut at most %.1f%% of a corner's weight" % (plan["node"]["name"], 100 * (1 - w.sum(1)).max()))
    moving = np.where(fixed, 0, w).sum(1, keepdims=True)  # what was cut goes back to the head side, so the neck keeps its share
    w = np.where(fixed, w, w * (1 - np.where(fixed, w, 0).sum(1, keepdims=True)) / np.maximum(moving, 1e-9))
    w /= w.sum(1, keepdims=True)
    j = np.where(w > 0, np.take_along_axis(joints, best, 1), 0)
    same = plan["share"].sum(1) == 0  # corners that don't swing keep exactly what they had
    j[same], w[same] = old_j[same], old_w[same]
    at["JOINTS_0"], at["WEIGHTS_0"] = glb.add(j, at["JOINTS_0"]), glb.add(w.astype(np.float32), at["WEIGHTS_0"])


def report(plans, scalp):
    mid = (scalp.min(0) + scalp.max(0)) / 2
    print("%-12s %7s %9s %9s  tip (x, y, z)" % ("chain", "strands", "bone 1", "bone 2"))
    for plan in plans:
        for c in plan["chains"]:
            j = c["joints"]
            print("%-12s %7d %6.1f cm %6.1f cm  %s" % (c["name"], c["strands"], 100 * np.linalg.norm(j[1] - j[0]), 100 * np.linalg.norm(j[2] - j[1]),
                                                     " ".join("%.3f" % v for v in j[2])))
    lengths = [np.linalg.norm(c["joints"][i + 1] - c["joints"][i]) for plan in plans for c in plan["chains"] for i in (0, 1)]
    print("bone length: usual %.1f cm, shortest %.1f cm. A calm start for the springs in cloth.json: stiffness %.0f" % (
        100 * np.mean(lengths), 100 * min(lengths), CALM * np.mean(lengths)))
    outer = np.array([p for plan in plans for c in plan["chains"] for p in c["joints"][1:]])
    print("a ball inside the head at %s may have a radius up to %.3f m before it pushes a swinging joint at rest" % (
        " ".join("%.3f" % v for v in mid), np.linalg.norm(outer - mid, axis=1).min()))


# --- picture -------------------------------------------------------------------------------------

def swung(plan, axis, degrees):
    """The corners when every swinging bone turns by `degrees` about `axis`."""
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]], float)
    a = np.radians(degrees)
    r = np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k
    pos = plan["pos"]
    out = pos * (1 - plan["share"].sum(1, keepdims=True))
    for i, c in enumerate(plan["chains"]):
        j0, j1 = c["joints"][:2]
        first = (pos - j0) @ r.T + j0
        second = ((pos - j1) @ r.T + j1 - j0) @ r.T + j0
        out += plan["share"][:, 2 * i:2 * i + 1] * first + plan["share"][:, 2 * i + 1:2 * i + 2] * second
    return out


def stretch(plan, moved):
    edges = np.concatenate([plan["tris"][:, [0, 1]], plan["tris"][:, [1, 2]], plan["tris"][:, [2, 0]]])
    edges = edges[plan["share"][edges].sum((1, 2)) > 0]
    before, after = (np.linalg.norm(p[edges[:, 0]] - p[edges[:, 1]], axis=1) for p in (plan["pos"], moved))
    rate = (after / np.maximum(before, 1e-9))[before > 0.002]
    return np.percentile(rate, [1, 50, 99])


def look(source, plans, out):
    """One picture: hair at rest (a colour per chain, from three sides), then bent two ways, in the model's own colours."""
    import colorsys
    import bpy
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=source)
    scene = bpy.context.scene
    turned = lambda p: np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1)  # noqa: E731  (glb axes to Blender's)
    everything = np.concatenate([p["pos"] for p in plans])
    centre = Vector(turned(((everything.min(0) + everything.max(0)) / 2)[None])[0])
    size = float((everything.max(0) - everything.min(0)).max()) * 1.25
    scene.render.engine, scene.cycles.samples, scene.cycles.device, scene.cycles.max_bounces = "CYCLES", 10, "CPU", 2
    scene.render.threads_mode, scene.render.threads = "FIXED", 4
    scene.render.resolution_x = scene.render.resolution_y = 420
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.8, 0.8, 0.85, 1)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.rotation_euler = (0.7, 0.2, 0.3)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", size
    scene.collection.objects.link(sun)
    scene.collection.objects.link(cam)
    scene.camera = cam
    objects = [scene.objects[p["node"]["name"]] for p in plans]
    for p, o in zip(plans, objects):
        if len(o.data.vertices) != len(p["pos"]):
            print("no picture: %s has more surfaces than the one that swings" % o.name)
            return

    def shape(moves):
        for o, p, m in zip(objects, plans, moves):
            for mod in list(o.modifiers):
                o.modifiers.remove(mod)
            o.parent = None
            o.matrix_world.identity()
            o.data.vertices.foreach_set("co", turned(m).astype(np.float32).ravel())
            o.data.update()
    own = [[m for m in o.data.materials] for o in objects]

    def paint(on):
        for o, p, mats in zip(objects, plans, own):
            o.data.materials.clear()
            if not on:
                for m in mats:
                    o.data.materials.append(m)
                o.data.polygons.foreach_set("material_index", np.zeros(len(o.data.polygons), np.int32))
                continue
            for k in range(len(p["chains"]) + 1):
                m = bpy.data.materials.new("chain")
                m.use_nodes = True
                rgb = (0.25, 0.25, 0.25) if k == len(p["chains"]) else colorsys.hsv_to_rgb(k * 0.618 % 1, 0.85, 0.9)
                m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*rgb, 1)
                o.data.materials.append(m)
            both = p["share"][:, 0::2] + p["share"][:, 1::2]
            top = np.where(both.sum(1) > 0.02, both.argmax(1), len(p["chains"]))
            o.data.polygons.foreach_set("material_index", top[p["tris"]].max(1).astype(np.int32) if len(p["tris"]) == len(o.data.polygons) else np.zeros(len(o.data.polygons), np.int32))
    cells, temp = [], tempfile.mkdtemp()

    def shot(direction):
        d = Vector(direction).normalized()
        cam.location, cam.rotation_euler = centre + d * 3, (-d).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(temp, "%d.png" % len(cells))
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(scene.render.filepath)
        cells.append(np.array(image.pixels, np.float32).reshape(420, 420, 4))
    views = ((0, -1, 0), (1, 0, 0), (0, 1, 0))
    shape([p["pos"] for p in plans])
    paint(True)
    for v in views:
        shot(v)
    paint(False)
    for axis, sign in (((0, 0, 1), 1), ((1, 0, 0), 1), ((1, 0, 0), -1)):
        shape([swung(p, axis, LOOK_TURN * sign) for p in plans])
        for v in views:
            shot(v)
    rows = [np.concatenate(cells[i:i + 3], 1) for i in range(0, len(cells), 3)]
    sheet = np.concatenate(rows[::-1], 0)  # Blender counts rows from the bottom
    image = bpy.data.images.new("sheet", sheet.shape[1], sheet.shape[0])
    image.pixels.foreach_set(sheet.ravel())
    image.filepath_raw, image.file_format = out, "PNG"
    image.save()
    print("picture:", out, "(rows: chains at rest, bent sideways, bent forward, bent back)")


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    cid = args[0]
    path = os.path.join(ROOT, "assets", "characters", cid, cid + ".glb")
    glb = Glb(path)
    if undo(glb):
        print("took away the bones of the last run")
    if "--undo" in args:
        glb.write(path)
        return
    base_json, base_bin = json.dumps(glb.g, sort_keys=True), bytes(glb.bin)
    cfg = json.load(open(args[args.index("--config") + 1] if "--config" in args else os.path.join(ROOT, "pipeline", cid, "hair_bones.json")))
    scalp = positions(glb, cfg["scalp_piece"])
    plans = [plan_piece(glb, p, scalp) for p in cfg["pieces"]]
    skin = glb.g["skins"][0]
    meshes = glb.g["meshes"]
    note = {"count": {k: len(glb.g[k]) for k in LISTS}, "bytes": len(glb.bin), "joints": len(skin["joints"]),
            "inverse_binds": skin["inverseBindMatrices"], "prims": [], "children": []}
    for plan in plans:
        at = plan["prim"]["attributes"]
        note["prims"].append([*next((i, k) for i, m in enumerate(meshes) for k, q in enumerate(m["primitives"]) if q is plan["prim"]), at["JOINTS_0"], at["WEIGHTS_0"]])
        holder = next(j for j in skin["joints"][:note["joints"]] if glb.g["nodes"][j].get("name") == plan["parent"])
        if holder not in [c[0] for c in note["children"]]:
            children = glb.g["nodes"][holder].get("children")
            note["children"].append([holder, None if children is None else list(children)])
    for plan in plans:
        write_weights(glb, plan, add_bones(glb, plan))
        for name, axis in (("sideways", (0, 0, 1)), ("forward or back", (1, 0, 0))):
            print("bent %s by %g degrees a bone: edge lengths x%.2f to x%.2f (1%% and 99%%)" % ((name, LOOK_TURN) + tuple(stretch(plan, swung(plan, axis, LOOK_TURN))[[0, 2]])))
    glb.g["asset"].setdefault("extras", {})[NOTE] = note
    report(plans, scalp)
    names = {j: glb.g["nodes"][j].get("name") for j in skin["joints"]}
    above = {c: names[j] for j in skin["joints"] for c in glb.g["nodes"][j].get("children", []) if c in names}
    if "--dry" not in args:
        work = os.path.join(ROOT, "pipeline", cid, "work")
        os.makedirs(work, exist_ok=True)
        with open(os.path.join(work, "bones.json"), "w") as f:  # so cloth_setup.py needs no Godot run
            json.dump({"bones": [{"name": n, "parent": above.get(j, "")} for j, n in names.items()]}, f)
    out = path if "--dry" not in args else os.path.join(tempfile.mkdtemp(), "dry.glb")
    glb.write(out)
    check = Glb(out)
    undo(check)
    if json.dumps(check.g, sort_keys=True) != base_json or bytes(check.bin) != base_bin:
        sys.exit("STOP: taking the bones away again does not give the original model back")
    print("checked: without the new bones the file is the original, to the byte. %d bones added, now %d. %.1f MB" % (
        len(skin["joints"]) - note["joints"], len(skin["joints"]), os.path.getsize(out) / 1e6))
    if "--look" in args:
        look(out, plans, args[args.index("--look") + 1])


if __name__ == "__main__":
    main()
