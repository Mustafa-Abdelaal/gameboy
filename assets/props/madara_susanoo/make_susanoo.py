"""Builds Madara's first-form Susanoo: a bare blue giant from the waist up, two faces, four arms, four flame blades.

    BLENDER_BIN=<blender 5.3> tools/blender/run_blender.sh assets/props/madara_susanoo/make_susanoo.py [-- --render]

The body starts from "GEO-body_male_realistic" of Blender's free Human Base Meshes bundle (CC0), read from
inbox/madara/human_base_meshes/ (docs/assets.md says where to download it). This script widens it, cuts it at the
waist, gives it a second pair of arms and a modelled head, melts all of that into one skin, and lays the glowing
line drawing on it. It writes assets/props/madara_susanoo/madara_susanoo.glb; make_susanoo_props.gd (beside this
file) makes the game's scene from it. With --render: clay pictures in trash/madara_review/susanoo/.

Look numbers only, nothing here is gameplay. Metres, Blender's directions: Z up, the giant's front is -Y, its own
left is +X, the floor is z = 0 (its waist). "Human" numbers below are those of the base mesh (1.68 m tall).

What the vertices carry for the shaders:
  UV   = place in the rest pose, x and height        UV2 = place in the rest pose, depth, and "birth" (when `build` shows it)
  COLOR (lines) r = across the line, g = strength    COLOR (torn edges) r = along, g = from the root to the tip
"""
import math
import os
import random
import resource
import sys

import bmesh
import bpy
import numpy as np
import openvdb
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

BUNDLE = os.path.abspath("inbox/madara/human_base_meshes/human-base-meshes-bundle-v1.4.1/human_base_meshes_bundle.blend")
OUT = os.path.abspath("assets/props/madara_susanoo/madara_susanoo.glb")
PICTURES = os.path.abspath("trash/madara_review/susanoo")

SCALE = 13.0          # human metres to giant metres
CUT = 0.93            # human height of the waist: the giant's floor
VOXEL = 0.042
SKIN_TRIS, OUTLINE_TRIS, HALO_TRIS = 62000, 24000, 6000

# joints of the left arm of the base mesh, human metres
SHOULDER = Vector((0.185, 0.022, 1.345))
ELBOW = Vector((0.287, 0.022, 1.095))
WRIST = Vector((0.378, -0.046, 0.868))
WIDEN = 0.100         # each shoulder goes out by this much
FINGERS = ["Thumb", "Index", "Middle", "Ring", "Little"]
ARMS = ["FrontL", "FrontR", "BackL", "BackR"]
# the back pair sits lower and further back, and points away behind
BACK_SHIFT = Vector((-0.10, 1.25, -0.75))
BACK_TURN = (28.0, -32.0)   # degrees: swung to the back, lifted to the side

NECK_Z = 6.35         # giant metres: where the head joins
CHIN = Vector((0.0, 0.0, 6.55))   # zero point of the head's own numbers

random.seed(7)
np.random.seed(7)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def giant(p):
    return Vector((p[0] * SCALE, p[1] * SCALE, (p[2] - CUT) * SCALE))


# ------------------------------------------------------------------ the base body, made heroic


def coords(mesh):
    out = np.empty(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", out)
    return out.reshape(-1, 3)


def triangles(mesh):
    mesh.calc_loop_triangles()
    out = np.empty(len(mesh.loop_triangles) * 3, dtype=np.int32)
    mesh.loop_triangles.foreach_get("vertices", out)
    return out.reshape(-1, 3)


def base_mesh(levels):
    with bpy.data.libraries.load(BUNDLE) as (_, wanted):
        wanted.objects = ["GEO-body_male_realistic"]
    source = wanted.objects[0]
    bpy.context.scene.collection.objects.link(source)
    source.location = (0, 0, 0)
    source.modifiers[0].levels = levels
    mesh = bpy.data.meshes.new_from_object(source.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(source)
    return mesh


def is_arm(p):
    """How much a point (human) belongs to an arm and not to the chest: 0..1."""
    ax, z = np.abs(p[:, 0]), p[:, 2]
    inner = np.where(z < 1.20, 0.172 + (1.20 - z) * 0.30, 0.172)
    return step(-0.012, 0.012, ax - inner)


def heroic(points):
    """Human numbers in, human numbers out: wide shoulders, deep chest, narrow waist, thick arms, big hands."""
    p = points.copy()
    side = np.where(p[:, 0] < 0, -1.0, 1.0)
    p[:, 0] = np.abs(p[:, 0])
    arm = is_arm(p)
    # arms: thicker around their own line, and larger hands
    chain = [np.array(SHOULDER), np.array(ELBOW), np.array(WRIST)]
    chain.append(chain[2] + (chain[2] - chain[1]) * 0.85)
    best = np.full(len(p), 1e9)
    foot = np.zeros_like(p)
    along = np.zeros(len(p))
    for i in range(3):
        a, b = chain[i], chain[i + 1]
        t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0.0, 1.0)
        near = a + t[:, None] * (b - a)
        far = np.linalg.norm(p - near, axis=1)
        pick = far < best
        best[pick], foot[pick], along[pick] = far[pick], near[pick], (i + t)[pick]
    thick = np.interp(along, [0.0, 0.3, 0.75, 1.0, 1.3, 1.85, 2.0], [1.24, 1.56, 1.50, 1.32, 1.52, 1.30, 1.0])
    blend = arm * step(0.0, 0.12, along)
    out = foot + (p - foot) * thick[:, None]
    hand = along >= 1.97
    grown = np.array(WRIST) + (p - np.array(WRIST)) * 1.32
    w = step(1.94, 2.06, along)[:, None] * (hand | (along > 1.94))[:, None]
    out = out * (1 - w) + grown * w
    p = p * (1 - blend[:, None]) + out * blend[:, None]
    # chest: a wedge
    z = p[:, 2]
    wide = 0.92 + 0.42 * step(1.00, 1.27, z) - 0.30 * step(1.36, 1.43, z)
    torso = np.stack([p[:, 0] * wide, p[:, 1] * (1.12 + 0.26 * step(1.0, 1.25, z) - 0.2 * step(1.37, 1.43, z)), z], axis=1)
    moved = p + np.array([WIDEN, 0, 0])
    a = np.maximum(arm, step(0.13, 0.20, p[:, 0]) * step(1.22, 1.30, z))[:, None]
    p = torso * (1 - a) + moved * a
    p[:, 0] *= side
    return p


def heroic_joint(v):
    return Vector((v.x + WIDEN, v.y, v.z))


def hand_point(v):
    grown = WRIST + (v - WRIST) * 1.32
    return heroic_joint(grown)


def find_fingers(points, tris):
    """Middle lines of the five fingers of the left hand, human numbers before the warp: name -> 4 points."""
    ahead = (WRIST - ELBOW).normalized()
    rel = points - np.array(WRIST)
    far = rel @ np.array(ahead)
    in_hand = (points[:, 0] > 0.30) & (far > -0.01)
    found = {}
    # walk outwards along the hand: keep the cut with five loose pieces (the thumb splits off first)
    pieces_best = None
    for cut in np.arange(0.060, 0.125, 0.0025):
        keep = in_hand & (np.linalg.norm(rel, axis=1) > cut)
        ids = np.nonzero(keep)[0]
        parent = {i: i for i in ids}

        def root(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i
        for a, b, c in tris[np.all(keep[tris], axis=1)]:
            parent[root(a)] = root(b)
            parent[root(b)] = root(c)
        groups = {}
        for i in ids:
            groups.setdefault(root(i), []).append(i)
        big = [np.array(g) for g in groups.values() if len(g) > 40]
        if len(big) == 5:
            pieces_best = (cut, big)
            break
    if pieces_best is None:
        raise SystemExit("make_susanoo: could not find five fingers")
    cut, big = pieces_best
    print("FINGERS cut at", round(float(cut), 4), [len(b) for b in big])
    big.sort(key=lambda g: points[g][:, 1].mean())   # thumb and index are nearest to the front (-Y)
    tips = []
    for g in big:
        q = points[g]
        tip = q[np.linalg.norm(q - np.array(WRIST), axis=1).argmax()]
        tips.append((g, tip))
    # the thumb ends nearest to the wrist
    thumb = min(range(5), key=lambda i: np.linalg.norm(tips[i][1] - np.array(WRIST)) + 0.02 * i)
    order = [thumb] + [i for i in range(5) if i != thumb]
    for name, i in zip(FINGERS, order):
        g, tip = tips[i]
        q = points[g]
        root_at = q[np.linalg.norm(q - np.array(WRIST), axis=1).argsort()[:30]].mean(0)
        line = []
        for t in (0.0, 0.42, 0.74, 1.0):
            at = root_at + (tip - root_at) * t
            d = (tip - root_at) / np.linalg.norm(tip - root_at)
            near = np.abs((q - at) @ d) < 0.005
            line.append(Vector(q[near].mean(0)) if near.sum() > 6 and t < 1.0 else Vector(at))
        found[name] = line
    return found


# ------------------------------------------------------------------ bones


def back_matrix(side):
    """Moves a front arm (giant metres) to the place of the back one on the same side."""
    pivot = giant(heroic_joint(SHOULDER))
    turn = Matrix.Rotation(math.radians(BACK_TURN[0]), 4, "Z") @ Matrix.Rotation(math.radians(BACK_TURN[1]), 4, "Y")
    left = Matrix.Translation(pivot + BACK_SHIFT) @ turn @ Matrix.Translation(-pivot)
    if side == "L":
        return left
    mirror = Matrix.Diagonal((-1, 1, 1, 1))
    return mirror @ left @ mirror


def arm_joints(arm, fingers):
    """Every joint of one arm in giant metres."""
    side, back = arm[-1], arm.startswith("Back")

    def place(v):
        v = giant(v)
        if side == "R":
            v.x = -v.x
        return back_matrix(side) @ v if back else v
    out = {
        "Shoulder": place(heroic_joint(Vector((0.055, 0.03, 1.375)))),
        "UpperArm": place(heroic_joint(SHOULDER)),
        "ForeArm": place(heroic_joint(ELBOW)),
        "Hand": place(heroic_joint(WRIST)),
    }
    for name in FINGERS:
        out[name] = [place(hand_point(v)) for v in fingers[name]]
    if back:
        out["Shoulder"] = out["UpperArm"].lerp(Vector((0, 0.6, out["UpperArm"].z)), 0.75)
    return out


def make_rig(fingers):
    data = bpy.data.armatures.new("Susanoo")
    rig = bpy.data.objects.new("Susanoo", data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")

    def bone(name, head, tail, parent=None, axis=None):
        b = data.edit_bones.new(name)
        b.head, b.tail = head, tail
        if parent:
            b.parent = data.edit_bones[parent]
        if axis is not None:
            b.align_roll(axis)
        return b
    front = Vector((0, -1, 0))
    bone("Hips", (0, 0, 0), (0, 0, 1.9), None, front)
    bone("Spine", (0, 0, 1.9), (0, 0, 3.9), "Hips", front)
    bone("Chest", (0, 0, 3.9), (0, 0, 6.0), "Spine", front)
    bone("Neck", (0, 0, 6.0), (0, 0, 6.9), "Chest", front)
    bone("Head", (0, 0, 6.9), (0, 0, 9.0), "Neck", front)
    joints = {}
    for arm in ARMS:
        j = arm_joints(arm, fingers)
        joints[arm] = j
        knuckles = sum((j[f][0] for f in FINGERS[1:]), Vector()) / 4
        across = (j["Little"][0] - j["Index"][0]).normalized()
        palm = across.cross(knuckles - j["Hand"]).normalized()   # out of the palm or the back of the hand
        thumb_side = (j["Thumb"][3] - j["Hand"]) - (knuckles - j["Hand"]) * 0.5
        if palm.dot(thumb_side) < 0:
            palm = -palm        # the thumb always lies on the palm's side
        j["palm"], j["across"], j["knuckles"] = palm, across, knuckles
        bend = (j["Hand"] - j["ForeArm"]).cross(j["ForeArm"] - j["UpperArm"]).normalized()
        bone(arm + "_Shoulder", j["Shoulder"], j["UpperArm"], "Chest", front)
        bone(arm + "_UpperArm", j["UpperArm"], j["ForeArm"], arm + "_Shoulder", bend)
        bone(arm + "_ForeArm", j["ForeArm"], j["Hand"], arm + "_UpperArm", bend)
        bone(arm + "_Hand", j["Hand"], knuckles, arm + "_ForeArm", palm)
        for f in FINGERS:
            for i in range(3):
                bone(f"{arm}_{f}{i + 1}", j[f][i], j[f][i + 1], arm + "_Hand" if i == 0 else f"{arm}_{f}{i}", palm)
        # where a blade sits: the middle of the closed fist, its +Y out of the thumb's side of the fist
        fist = j["Hand"].lerp(knuckles, 0.80) + palm * 0.34
        bone(arm + "_Blade", fist, fist - across, arm + "_Hand", (knuckles - j["Hand"]))
        j["fist"] = fist
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig, joints


# ------------------------------------------------------------------ closed pieces, and one skin around them all


def closed(points, tris, keep=None, planes=()):
    bm = bmesh.new()
    verts = [bm.verts.new(p) for p in points]
    for t in tris:
        bm.faces.new([verts[i] for i in t])
    if keep is not None:
        bmesh.ops.delete(bm, geom=[v for i, v in enumerate(verts) if not keep[i]], context="VERTS")
    for at, normal in planes:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=at, plane_no=normal, clear_outer=True)
    # only the largest piece (eye sockets and the like fall away)
    bm.verts.ensure_lookup_table()
    seen, groups = set(), []
    for v in bm.verts:
        if v in seen:
            continue
        stack, group = [v], []
        seen.add(v)
        while stack:
            x = stack.pop()
            group.append(x)
            for e in x.link_edges:
                y = e.other_vert(x)
                if y not in seen:
                    seen.add(y)
                    stack.append(y)
        groups.append(group)
    groups.sort(key=len, reverse=True)
    for group in groups[1:]:
        bmesh.ops.delete(bm, geom=group, context="VERTS")
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    mesh = bpy.data.meshes.new("piece")
    bm.to_mesh(mesh)
    bm.free()
    return coords(mesh), triangles(mesh)


class Field:
    """A block of space holding the distance to a surface (negative inside)."""

    def __init__(self, low, high):
        self.low = np.floor(np.array(low) / VOXEL).astype(int)
        self.shape = tuple((np.ceil(np.array(high) / VOXEL).astype(int) - self.low + 1).tolist())
        self.values = np.full(self.shape, BAND, dtype=np.float32)

    def part(self, low, high):
        """A smaller block inside this one (to save memory): its slices and its x, y, z."""
        cut = [slice(max(0, int(a / VOXEL) - l), min(n, int(b / VOXEL) - l)) for a, b, l, n in zip(low, high, self.low, self.shape)]
        axes = [((np.arange(c.start, c.stop) + l) * VOXEL).astype(np.float32) for c, l in zip(cut, self.low)]
        return tuple(cut), np.meshgrid(*axes, indexing="ij", sparse=True)

    def add(self, values, melt):
        self.values = smooth_min(self.values, np.minimum(values, BAND), melt)

    def add_mesh(self, points, tris, melt):
        grid = openvdb.FloatGrid.createLevelSetFromPolygons(
            points.astype(np.float32), triangles=tris.astype(np.uint32),
            transform=openvdb.createLinearTransform(voxelSize=VOXEL), halfWidth=BAND / VOXEL)
        block = np.full(self.shape, BAND, dtype=np.float32)
        grid.copyToArray(block, ijk=tuple(int(v) for v in self.low))
        self.add(block, melt)

    def skin(self):
        grid = openvdb.FloatGrid()
        grid.background = BAND
        grid.copyFromArray(self.values, ijk=tuple(int(v) for v in self.low))
        grid.transform = openvdb.createLinearTransform(voxelSize=VOXEL)
        points, quads = grid.convertToQuads(isovalue=0.0)
        return points, quads


BAND = 0.42


def smooth_min(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


# ------------------------------------------------------------------ the head: a smooth mask on both sides

# the middle line of the hair, head numbers (metres from the chin): the point leans back and a little to the side
HAIR = [((0.0, 0.0, 1.55), 1.18), ((0.0, 0.0, 2.35), 1.20), ((0.02, 0.12, 3.15), 1.02), ((0.07, 0.42, 4.00), 0.74),
        ((0.15, 0.90, 4.85), 0.40), ((0.25, 1.50, 5.65), 0.07)]


def cone(x, y, z, a, b, ra, rb, flat=1.0):
    """Distance to a capsule whose radius changes from ra to rb. flat < 1 makes it thinner from side to side."""
    a, b = np.array(a), np.array(b)
    d = b - a
    px, py, pz = (x - a[0]) / flat, y - a[1], z - a[2]
    d2 = np.array([d[0] / flat, d[1], d[2]])
    t = np.clip((px * d2[0] + py * d2[1] + pz * d2[2]) / (d2 @ d2), 0.0, 1.0)
    return (np.sqrt((px - t * d2[0]) ** 2 + (py - t * d2[1]) ** 2 + (pz - t * d2[2]) ** 2) - (ra + (rb - ra) * t)) * min(1.0, flat)


def ball(x, y, z, at, r):
    r = np.array(r)
    q = np.sqrt(((x - at[0]) / r[0]) ** 2 + ((y - at[1]) / r[1]) ** 2 + ((z - at[2]) / r[2]) ** 2)
    return (q - 1.0) * r.min()


def head_field(field):
    block, (x, y, z) = field.part((-2.7, -3.2, 4.4), (2.7, 3.4, 12.6))
    x, y, z = x - CHIN.x, y - CHIN.y, z - CHIN.z
    ax = np.abs(x)
    f = -y            # to the front face
    g = np.abs(f)     # both faces at once
    # hair and skull, one teardrop
    head = None
    for (a, ra), (b, rb) in zip(HAIR, HAIR[1:]):
        part = cone(x, y, z, a, b, ra, rb, 0.92)
        head = part if head is None else smooth_min(head, part, 0.25)
    # the hair falls down the sides into a thick neck
    head = smooth_min(head, cone(x, y, z, (0, 0.05, -1.0), (0, 0.0, 1.6), 1.05, 1.12, 0.95), 0.3)
    # the mask: narrow, flat cheeks, long jaw, pointed chin
    face = ball(x, g, z, (0, 0.72, 1.40), (0.96, 0.84, 1.30))
    face = smooth_min(face, cone(x, g, z, (0, 0.95, 0.80), (0, 1.30, 0.06), 0.52, 0.17), 0.30)
    face = smooth_min(face, cone(ax, g, z, (0.10, 1.34, 1.84), (0.74, 1.08, 1.92), 0.15, 0.12), 0.22)      # brow
    face = smooth_min(face, ball(ax, g, z, (0.60, 1.04, 1.12), (0.24, 0.24, 0.26)), 0.25)                   # cheekbone
    socket = ball(ax, g, z, (0.41, 1.54, 1.56), (0.30, 0.24, 0.15))
    face = -smooth_min(-face, socket, 0.10)
    nose = cone(x, g, z, (0, 1.36, 1.86), (0, 1.80, 0.92), 0.08, 0.09, 0.80)
    nose = smooth_min(nose, cone(x, g, z, (0, 1.10, 0.98), (0, 1.70, 0.95), 0.15, 0.10), 0.10)
    face = smooth_min(face, nose, 0.10)
    whole = np.minimum(smooth_min(head, face, 0.10), BAND).astype(np.float32)
    field.values[block] = smooth_min(field.values[block], whole, 0.35)


# ------------------------------------------------------------------ building the skin and its weights


def build_skin(rig, joints, base_points, base_tris, warped):
    """One skin around body, second arms and head -> points, quads, and the points with known weights."""
    big = np.stack([warped[:, 0] * SCALE, warped[:, 1] * SCALE, (warped[:, 2] - CUT) * SCALE], axis=1)
    body = closed(big, base_tris, None, [((0, 0, -0.75), (0, 0, -1)), ((0, 0.0, NECK_Z + 0.2), (0, 0.10, 1))])
    # an arm alone: everything past a slanted cut through the shoulder
    shoulder, elbow = joints["FrontL"]["UpperArm"], joints["FrontL"]["ForeArm"]
    d = (elbow - shoulder).normalized()
    slope = (d + Vector((0.55, 0, 0))).normalized()
    keep = (is_arm(base_points) > 0.5) | (warped[:, 0] * SCALE > shoulder.x - 0.55)
    keep &= warped[:, 0] > 0
    arm = closed(big, base_tris, keep, [(shoulder - slope * 0.55, -slope)])
    field = Field((-10.4, -4.4, -4.4), (10.4, 6.4, 12.6))
    field.add_mesh(*body, 0.0)
    field.add_mesh(*arm, 0.0)
    field.add_mesh(arm[0] * np.array([-1.0, 1.0, 1.0]), arm[1][:, ::-1], 0.0)
    # the flesh that carries the back pair: from inside the chest to each back shoulder
    block, (x, y, z) = field.part((-6.0, -1.0, 1.5), (6.0, 4.6, 8.0))
    carry = np.full(np.broadcast_shapes(x.shape, y.shape, z.shape), BAND, dtype=np.float32)
    for side in "LR":
        at = joints["Back" + side]["UpperArm"]
        carry = np.minimum(carry, cone(x, y, z, (at.x * 0.22, 0.3, 5.0), (at.x * 0.98, at.y, at.z - 0.05), 1.5, 1.12)).astype(np.float32)
    field.values[block] = smooth_min(field.values[block], np.minimum(carry, BAND), 0.40)
    for side in "LR":
        m = back_matrix(side) if side == "L" else back_matrix(side) @ Matrix.Diagonal((-1, 1, 1, 1))
        turned = np.array([m @ Vector(p) for p in arm[0]])
        tris = arm[1] if side == "L" else arm[1][:, ::-1]
        field.add_mesh(turned, tris, 0.40)
    # a bull neck: one slope from the back of the head to the shoulders
    block, (x, y, z) = field.part((-4.6, -1.6, 3.6), (4.6, 2.8, 8.2))
    slope = smooth_min(cone(np.abs(x), y, z, (0.0, 0.40, 6.15), (2.9, 0.35, 5.45), 1.12, 0.80), BAND, 0.05)
    field.values[block] = smooth_min(field.values[block], np.minimum(slope, BAND).astype(np.float32), 0.42)
    head_field(field)
    points, quads = field.skin()
    return points, quads


def skin_weights(rig, joints, final, body_mesh_points, body_tris, base_points):
    """Heat weights on the plain two-armed body, then carried over to the melted skin by nearest place."""
    names = [b.name for b in rig.data.bones]
    index = {n: i for i, n in enumerate(names)}
    # a body with only the front arms, for Blender's own weighting
    arm_here = is_arm(base_points) > 0.5
    keep = (body_mesh_points[:, 2] < NECK_Z + 0.4) & (arm_here | (body_mesh_points[:, 2] > -1.6))
    points, tris = closed(body_mesh_points, body_tris, keep)
    mesh = bpy.data.meshes.new("weigh")
    mesh.from_pydata(points.tolist(), [], tris.tolist())
    ob = bpy.data.objects.new("weigh", mesh)
    bpy.context.scene.collection.objects.link(ob)
    for b in rig.data.bones:
        b.use_deform = not b.name.endswith("_Blade") and not b.name.startswith("Back") and b.name != "Head"
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    known = np.zeros((len(points), len(names)))
    groups = {g.index: g.name for g in ob.vertex_groups}
    for v in mesh.vertices:
        for g in v.groups:
            if groups[g.group] in index:
                known[v.index, index[groups[g.group]]] = g.weight
    empty = known.sum(1) < 1e-4
    print("WEIGHTS points without any:", int(empty.sum()), "of", len(points))
    if empty.mean() > 0.3:
        raise SystemExit("make_susanoo: automatic weights failed")
    bpy.data.objects.remove(ob)
    for b in rig.data.bones:
        b.use_deform = not b.name.endswith("_Blade")
    # below the armpit an arm never pulls at the waist, nor the waist at an arm
    tree = KDTree(len(body_mesh_points))
    for i, p in enumerate(body_mesh_points):
        tree.insert(p, i)
    tree.balance()
    of_arm = np.array([arm_here[tree.find(p)[1]] for p in points])
    arm_cols = np.array(["_" in n for n in names])
    low = points[:, 2] < (1.20 - CUT) * SCALE
    known[np.ix_(low & ~of_arm, arm_cols)] = 0
    known[np.ix_(low & of_arm, ~arm_cols)] = 0
    empty = known.sum(1) < 1e-4
    known[~empty] /= known[~empty].sum(1)[:, None]
    good = np.nonzero(~empty)[0]
    # sources: body and front arms, back arms
    places, weights = [points[good]], [known[good]]
    left = [i for i, n in enumerate(names) if n.startswith("FrontL_")]
    for side in "LR":
        front = [i for i, n in enumerate(names) if n.startswith(f"Front{side}_")]
        pick = good[known[good][:, front].sum(1) > 0.35]
        m = back_matrix(side)
        places.append(np.array([m @ Vector(p) for p in points[pick]]))
        w = known[pick].copy()
        for i in front:
            j = index[names[i].replace("Front", "Back")]
            w[:, j] = w[:, i]
            w[:, i] = 0
        weights.append(w)
    places, weights = np.concatenate(places), np.concatenate(weights)
    tree = KDTree(len(places))
    for i, p in enumerate(places):
        tree.insert(p, i)
    tree.balance()
    out = np.zeros((len(final), len(names)))
    for i, p in enumerate(final):
        total = 0.0
        for _, j, far in tree.find_n(p, 4):
            w = 1.0 / (far + 0.01)
            out[i] += weights[j] * w
            total += w
        out[i] /= total
    # neck and head by height
    z = final[:, 2] + 0.22 * np.abs(final[:, 1])
    body_part = 1.0 - step(5.9, 6.6, z) * step(2.6, 1.7, np.abs(final[:, 0]))
    head = step(6.4, 7.3, final[:, 2]) * (1.0 - body_part)
    head = np.maximum(head, step(6.6, 7.2, final[:, 2]) * (np.linalg.norm(final[:, :2], axis=1) < 2.2))
    neck = np.clip(1.0 - body_part - head, 0.0, 1.0)
    out *= np.clip(1.0 - head - neck, 0.0, 1.0)[:, None]
    out[:, index["Head"]] += head
    out[:, index["Neck"]] += neck
    return names, out


def smooth_weights(weights, edges, rounds, where=None):
    a, b = edges[:, 0], edges[:, 1]
    count = np.bincount(a, minlength=len(weights)) + np.bincount(b, minlength=len(weights))
    for _ in range(rounds):
        total = np.zeros_like(weights)
        for c in range(weights.shape[1]):
            if weights[:, c].any():
                total[:, c] = np.bincount(a, weights[b, c], len(weights)) + np.bincount(b, weights[a, c], len(weights))
        mixed = 0.5 * weights + 0.5 * total / np.maximum(count, 1)[:, None]
        weights = mixed if where is None else weights + (mixed - weights) * where[:, None]
    return weights


def four_best(weights):
    order = np.argsort(-weights, axis=1)[:, :4]
    out = np.zeros_like(weights)
    rows = np.arange(len(weights))[:, None]
    out[rows, order] = weights[rows, order]
    return out / np.maximum(out.sum(1), 1e-9)[:, None]


# ------------------------------------------------------------------ mesh objects with all the shader needs


def births(points, names, weights, joints):
    """When `build` shows a point: ribs 0..0.3 (set elsewhere), body 0.25..0.6, head to 0.7, arms 0.55..1."""
    out = 0.25 + 0.30 * np.clip(np.linalg.norm((points - np.array([0, 0, 3.6])) / np.array([3.6, 3.0, 4.0]), axis=1), 0, 1)
    head = step(6.2, 6.9, points[:, 2]) * (np.linalg.norm(points[:, :2], axis=1) < 2.6)
    out = np.where(head > 0.5, 0.52 + 0.2 * np.clip((points[:, 2] - 6.3) / 5.7, 0, 1), out)
    for arm in ARMS:
        cols = [i for i, n in enumerate(names) if n.startswith(arm + "_") and not n.endswith("_Shoulder")]
        part = weights[:, cols].sum(1)
        a, b, c = (np.array(joints[arm][k]) for k in ("UpperArm", "ForeArm", "Hand"))
        tip = c + (c - b) * 0.6
        t = np.zeros(len(points))
        best = np.full(len(points), 1e9)
        for i, (p, q) in enumerate(((a, b), (b, c), (c, tip))):
            s = np.clip((points - p) @ (q - p) / ((q - p) @ (q - p)), 0, 1)
            far = np.linalg.norm(points - (p + s[:, None] * (q - p)), axis=1)
            near = far < best
            best[near], t[near] = far[near], (i + s[near]) / 3.0
        start = 0.56 if arm.startswith("Front") else 0.64
        out = out * (1 - part) + (start + 0.34 * t) * part
    return out


def make_object(name, points, faces, names, weights, rest, birth, colors, rig):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(p) for p in points], [], [tuple(int(i) for i in f) for f in faces])
    mesh.validate()
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    loops = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", loops)
    # glTF turns the second number of a UV over, so it is stored turned over
    one = np.stack([rest[:, 0], 1.0 - rest[:, 2]], axis=1)
    two = np.stack([rest[:, 1], 1.0 - birth], axis=1)
    mesh.uv_layers.new(name="UVMap").uv.foreach_set("vector", one[loops].ravel())
    mesh.uv_layers.new(name="UVMap2").uv.foreach_set("vector", two[loops].ravel())
    if colors is not None:
        layer = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        layer.data.foreach_set("color", np.concatenate([colors, np.ones((len(colors), 1))], axis=1).ravel())
        mesh.color_attributes.active_color = layer
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    mesh.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))
    if weights is not None:
        for i, n in enumerate(names):
            used = np.nonzero(weights[:, i] > 0.004)[0]
            if len(used) == 0:
                continue
            group = ob.vertex_groups.new(name=n)
            for v in used:
                group.add([int(v)], float(weights[v, i]), "REPLACE")
        ob.parent = rig
        ob.modifiers.new("Armature", "ARMATURE").object = rig
    return ob


def decimated(points, faces, count):
    mesh = bpy.data.meshes.new("thin")
    mesh.from_pydata(points.tolist(), [], faces.tolist())
    ob = bpy.data.objects.new("thin", mesh)
    bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = count / (len(faces) * 2)
    out = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    return coords(out), triangles(out)


def relax(points, quads, rounds, keep_size=True, where=None):
    """Takes the little steps of the voxels out of the skin (Taubin: no shrinking)."""
    edges = np.unique(np.sort(np.concatenate([quads[:, [i, (i + 1) % 4]] for i in range(4)]), axis=1), axis=0)
    a, b = edges[:, 0], edges[:, 1]
    count = (np.bincount(a, minlength=len(points)) + np.bincount(b, minlength=len(points)))[:, None]
    p = points.astype(float)
    for r in range(rounds):
        for k in ((0.5, -0.52) if keep_size else (0.5,)):
            total = np.stack([np.bincount(a, p[b, c], len(p)) + np.bincount(b, p[a, c], len(p)) for c in range(3)], axis=1)
            p = p + k * (total / np.maximum(count, 1) - p) * (1.0 if where is None else where[:, None])
    return p, edges


# ------------------------------------------------------------------ the line drawing

# (points, width) in human numbers seen from the front: x to its left, height. Mirrored unless x is 0 all along.
CHEST = [
    ([(0.020, 1.385), (0.065, 1.372), (0.115, 1.386), (0.160, 1.404)], 1.0),              # collarbone
    ([(0.036, 1.196), (0.080, 1.176), (0.124, 1.184), (0.158, 1.226)], 1.2),              # under the breast muscle
    ([(0.166, 1.250), (0.152, 1.300), (0.122, 1.356)], 1.0),                              # breast muscle to shoulder
    ([(0.048, 1.330), (0.082, 1.296), (0.106, 1.250)], 0.7),
    # loose slanting strokes, falling to the middle
    ([(0.150, 1.176), (0.108, 1.128), (0.050, 1.098)], 1.1),
    ([(0.146, 1.112), (0.112, 1.062), (0.062, 1.020)], 1.1),
    ([(0.140, 1.040), (0.110, 0.994), (0.068, 0.944), (0.052, 0.905)], 1.1),
    ([(0.012, 1.150), (0.040, 1.134), (0.062, 1.138)], 0.7),
    ([(0.014, 1.044), (0.030, 1.012), (0.034, 0.968)], 0.7),
]
CHEST_MIDDLE = [([(0.0, 1.318), (0.002, 1.268), (0.0, 1.210)], 0.8)]
BACK = [
    ([(0.036, 1.425), (0.080, 1.404), (0.128, 1.398), (0.172, 1.402)], 1.1),              # top of the trapezius
    ([(0.030, 1.392), (0.066, 1.374), (0.110, 1.372)], 0.9),
    ([(0.165, 1.366), (0.112, 1.336), (0.066, 1.272), (0.030, 1.180)], 1.1),              # its lower edge
    ([(0.166, 1.322), (0.122, 1.296), (0.096, 1.244), (0.108, 1.204)], 1.0),              # shoulder blade
    ([(0.170, 1.262), (0.142, 1.232), (0.128, 1.190)], 0.8),
    ([(0.158, 1.180), (0.128, 1.116), (0.088, 1.056), (0.046, 1.004)], 1.1),              # the broad back muscle
    ([(0.146, 1.086), (0.126, 1.030), (0.120, 0.966)], 1.0),
    ([(0.050, 1.110), (0.052, 1.040), (0.040, 0.950)], 0.8),
]
# along the arm (0 shoulder, 1 elbow, 2 wrist) and around it in degrees (0 outside, 90 front, 180 inside, -90 back)
ARM_LINES = [
    ([(0.04, 112), (0.24, 84), (0.44, 48), (0.58, 14)], 1.2),            # shoulder cap, front and back
    ([(0.05, -100), (0.24, -70), (0.44, -36), (0.56, -6)], 1.2),
    ([(0.02, 40), (0.20, 34), (0.36, 18)], 0.8),
    ([(0.66, 16), (0.80, 22), (0.96, 34)], 1.0),
    ([(0.40, 88), (0.58, 72), (0.76, 70), (0.90, 84)], 1.0),
    ([(0.36, 156), (0.60, 160), (0.84, 146)], 1.0),
    ([(0.50, -72), (0.68, -78), (0.84, -92)], 1.0),
    ([(0.95, 60), (1.00, 92), (0.96, 126)], 0.9),
    ([(1.06, 20), (1.24, 38), (1.46, 62), (1.70, 78)], 1.1),
    ([(1.12, -24), (1.36, -16), (1.62, -4)], 1.0),
    ([(1.14, 132), (1.36, 140), (1.60, 134)], 1.0),
    ([(1.16, -88), (1.42, -80), (1.72, -70)], 0.9),
    ([(1.93, 22), (1.95, 60), (1.94, 100)], 0.8),
    ([(1.93, -40), (1.95, -80), (1.94, -120)], 0.8),
]
# head numbers (metres from the chin): x, height. On both faces.
FACE = [
    ([(1.00, 1.70), (0.93, 1.20), (0.78, 0.72), (0.52, 0.30), (0.26, 0.05)], 1.0),               # edge of the mask
    ([(0.12, 1.64), (0.10, 1.40), (0.10, 1.12), (0.13, 0.94), (0.0, 0.86)], 0.9),  # long nose
    ([(0.0, 0.560), (0.22, 0.555), (0.42, 0.530), (0.56, 0.440)], 1.0),                          # a plain grim mouth
    ([(0.0, 0.350), (0.16, 0.355), (0.28, 0.380)], 0.7),
    ([(0.0, 1.76), (0.09, 1.74), (0.17, 1.66)], 0.9),                                            # brow over the nose
    ([(0.52, 1.24), (0.55, 1.00), (0.50, 0.82)], 0.6),
]
NECK_LINES = [([(0.62, 0.20), (0.46, -0.25), (0.22, -0.72), (0.08, -1.10)], 1.0), ([(0.92, 0.45), (0.80, -0.10), (0.60, -0.66)], 0.9),
              ([(1.02, 0.10), (1.02, -0.35), (1.25, -0.75)], 0.8)]
LINE = 0.034          # half of a line's bright middle, metres
GLOW = 4.6            # the soft light beside it reaches this many times further


class Surface:
    def __init__(self, points, tris, weights, birth):
        self.points, self.weights, self.birth = points, weights, birth
        self.tree = BVHTree.FromPolygons([tuple(p) for p in points], [tuple(int(i) for i in t) for t in tris])
        self.near = KDTree(len(points))
        for i, p in enumerate(points):
            self.near.insert(p, i)
        self.near.balance()

    def snap(self, p):
        at, normal, _, _ = self.tree.find_nearest(p)
        return at, normal

    def cast(self, start, way, reach=12.0):
        at, normal, _, _ = self.tree.ray_cast(start, way, reach)
        return at

    def weigh(self, p):
        w, b, total = 0.0, 0.0, 0.0
        for _, i, far in self.near.find_n(p, 3):
            k = 1.0 / (far + 0.02)
            w, b, total = w + self.weights[i] * k, b + self.birth[i] * k, total + k
        return w / total, b / total


def curve(points, step_size):
    """A smooth line through the points, cut into steps."""
    pts = [Vector(p) for p in points]
    if len(pts) == 2:
        pts = [pts[0], (pts[0] + pts[1]) / 2, pts[1]]
    ends = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    dense = []
    for i in range(1, len(ends) - 2):
        p0, p1, p2, p3 = ends[i - 1:i + 3]
        for k in range(24):
            t = k / 24
            dense.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    dense.append(pts[-1])
    length = [0.0]
    for a, b in zip(dense, dense[1:]):
        length.append(length[-1] + (b - a).length)
    n = max(3, int(length[-1] / step_size))
    out, k = [], 0
    for i in range(n + 1):
        want = length[-1] * i / n
        while k < len(length) - 2 and length[k + 1] < want:
            k += 1
        span = max(length[k + 1] - length[k], 1e-9)
        out.append(dense[k].lerp(dense[k + 1], (want - length[k]) / span))
    return out


class Lines:
    def __init__(self, surface):
        self.s = surface
        self.points, self.faces, self.colors, self.weights, self.births = [], [], [], [], []

    def add(self, path, width=1.0, taper=(0.35, 0.45), lift=0.03, core=1.0):
        """A ribbon along `path` that hugs the skin. taper: share of the length each end needs to get full."""
        path = curve(path, 0.16)
        snapped = [self.s.snap(p) for p in path]
        base = len(self.points)
        n = len(snapped)
        across = 5
        for i, (at, normal) in enumerate(snapped):
            ahead = (snapped[min(i + 1, n - 1)][0] - snapped[max(i - 1, 0)][0]).normalized()
            side = normal.cross(ahead).normalized()
            t = i / (n - 1)
            strength = min(1.0, (t + 0.02) / taper[0] if taper[0] else 1.0, (1 - t + 0.02) / taper[1] if taper[1] else 1.0)
            strength = 0.25 + 0.75 * max(0.0, strength) ** 0.7
            half = LINE * width * (1 + GLOW)
            w, b = self.s.weigh(at)
            for k in range(across):
                v = k / (across - 1)
                p = at + side * half * (v * 2 - 1)
                on, up = self.s.snap(p)
                if (on - p).length > half * 0.9:
                    on, up = p, normal
                self.points.append(on + up * lift)
                self.colors.append((v, strength * core, random.random()))
                self.weights.append(w)
                self.births.append(b)
        for i in range(n - 1):
            for k in range(across - 1):
                a = base + i * across + k
                self.faces.append((a, a + 1, a + across + 1, a + across))


def shaky(points, amount):
    return [tuple(c + random.uniform(-amount, amount) for c in p) for p in points]


def draw_lines(surface, joints, base_points, base_tris, warped):
    lines = Lines(surface)
    big = np.stack([warped[:, 0] * SCALE, warped[:, 1] * SCALE, (warped[:, 2] - CUT) * SCALE], axis=1)
    plain = BVHTree.FromPolygons([tuple(p) for p in base_points], [tuple(int(i) for i in t) for t in base_tris])
    corners = base_tris

    def follow(p):
        """A place on the plain human skin -> the same place on the giant."""
        at, normal, face, _ = plain.find_nearest(p)
        tri = corners[face]
        a, b, c = (Vector(base_points[i]) for i in tri)
        n = (b - a).cross(c - a)
        area = max(n.length_squared, 1e-18)
        u = (c - b).cross(at - b).dot(n) / area
        v = (a - c).cross(at - c).dot(n) / area
        return Vector(big[tri[0]] * u + big[tri[1]] * v + big[tri[2]] * (1 - u - v))
    for table, way in ((CHEST, 1), (CHEST_MIDDLE, 1), (BACK, -1)):
        for points, width in table:
            for side in ((1, -1) if points[0][0] + points[-1][0] > 0 else (1,)):
                path = []
                for x, z in curve_flat(shaky(points, 0.0035 if table is not CHEST_MIDDLE else 0.0015), 0.012):
                    at = plain.ray_cast(Vector((x * side, -way * 1.0, z)), Vector((0, way, 0)))[0]
                    if at is not None:
                        path.append(follow(at))
                if len(path) > 2:
                    lines.add(path, width)
    chain = [SHOULDER, ELBOW, WRIST]
    for arm in ARMS:
        side = -1 if arm[-1] == "R" else 1
        move = back_matrix(arm[-1]) if arm.startswith("Back") else Matrix.Identity(4)
        for points, width in ARM_LINES:
            path = []
            for t, angle in curve_flat([(p[0] * 100 + random.uniform(-2, 2), p[1] + random.uniform(-6, 6)) for p in points], 6.0):
                t /= 100
                i = 0 if t < 1 else 1
                a, b = chain[i], chain[i + 1]
                d = (b - a).normalized()
                # the direction bends smoothly around the elbow
                if i == 1:
                    d = (chain[1] - chain[0]).normalized().lerp(d, min(1.0, 0.5 + (t - 1) * 2)).normalized()
                else:
                    d = d.lerp((chain[2] - chain[1]).normalized(), max(0.0, (t - 0.75) * 2)).normalized()
                front = (Vector((0, -1, 0)) - d * Vector((0, -1, 0)).dot(d)).normalized()
                outer = d.cross(front)
                if outer.x < 0:
                    outer = -outer
                r = math.radians(angle)
                out = outer * math.cos(r) + front * math.sin(r)
                centre = a.lerp(b, t - i)
                at = plain.ray_cast(centre + out * 0.004, out, 0.12)[0]
                if at is None:
                    continue
                p = follow(at)
                p.x *= side
                path.append(move @ p)
            if len(path) > 2:
                lines.add(path, width)
        # knuckles and a line down each finger
        j = joints[arm]
        for f in FINGERS[1:]:
            up = -j["palm"]
            k = j[f][0]
            lines.add([k + up * 0.4 - j["across"] * 0.12, k + up * 0.45, k + up * 0.4 + j["across"] * 0.12], 0.55)
            back = j["Hand"].lerp(k, 0.45)
            lines.add([k + up * 0.4, back.lerp(k, 0.4) + up * 0.45, back + up * 0.4], 0.5)
    # the head: lines cast onto both faces
    for face in (-1, 1):
        for points, width in FACE + NECK_LINES:
            for side in (1, -1):
                path = []
                for x, z in curve_flat(points, 0.07):
                    at = surface.cast(CHIN + Vector((x * side, face * 4.0, z)), Vector((0, -face, 0)), 8.0)
                    if at is not None:
                        path.append(at)
                if len(path) > 2:
                    ends = (0.12, 0.3) if points[-1][0] else (0.25, 0.0)
                    lines.add(path, width * 0.62, ends)
        # rims of the eyes
        for side in (1, -1):
            path = []
            for k in range(25):
                r = k / 24 * math.tau
                x, z = eye_shape(r, 1.30)
                at = surface.cast(CHIN + Vector((side * x, face * 4.0, z)), Vector((0, -face, 0)), 8.0)
                if at is not None:
                    path.append(at)
            lines.add(path, 0.5, (0.0, 0.0))
    # strands of hair from the brow, the temples and the neck up to the one tip
    spine = curve([p for p, _ in HAIR], 0.12)
    tip = Vector(HAIR[-1][0])
    starts = [(-86, 1.80), (-70, 1.84), (-52, 1.80), (-34, 1.62), (-17, -0.45), (0, -0.70), (17, -0.45), (34, 1.62), (52, 1.80), (70, 1.84)]
    for half in (0, 180):
        for angle, low in starts:
            angle = angle + half + random.uniform(-2.5, 2.5)
            high = random.uniform(4.9, 5.45)
            path = []
            for k in range(41):
                z = low + (high - low) * k / 40
                centre = Vector((0, 0, z))
                for a, b in zip(spine, spine[1:]):
                    if a.z <= z <= b.z:
                        centre = a.lerp(b, (z - a.z) / max(b.z - a.z, 1e-6))
                        break
                r = math.radians(angle + 2.0 * math.sin(k * 0.12 + angle))
                out = Vector((math.cos(r), math.sin(r), 0))
                at = surface.cast(CHIN + centre + out * 3.0, -out, 3.0)
                if at is not None:
                    path.append(at)
            if len(path) > 4:
                lines.add(path, 0.72, (0.12, 0.25))
    return lines


def curve_flat(points, step_size):
    return [(p.x, p.y) for p in curve([(p[0], p[1], 0) for p in points], step_size)]


def eye_shape(r, grow=1.0):
    """The outline of an eye: x and height in head numbers, slanting down to the nose."""
    x = 0.285 * math.cos(r) * grow
    z = 0.145 * math.sin(r) * (1.0 + 0.35 * math.sin(r)) * grow
    return 0.43 + x, 1.54 + z + 0.30 * x


# ------------------------------------------------------------------ eyes, ribs, torn edges, blade


def make_eyes(surface):
    points, faces, colors = [], [], []
    for face in (-1, 1):
        for side in (1, -1):
            base = len(points)
            rings = [0.0, 0.5, 0.85, 1.0]
            for ring in rings:
                for k in range(20 if ring else 1):
                    x, z = eye_shape(k / 20 * math.tau, ring)
                    if not ring:
                        x, z = 0.43, 1.54
                    at = surface.cast(CHIN + Vector((side * x, face * 4.0, z)), Vector((0, -face, 0)), 8.0)
                    at = at or CHIN + Vector((side * x, face * 1.2, z))
                    points.append(at + Vector((0, face * (0.05 + 0.05 * (1 - ring)), 0)))
                    colors.append((ring, 1, 0))
            for k in range(20):
                n = (k + 1) % 20
                faces.append((base, base + 1 + k, base + 1 + n))
                for r in range(len(rings) - 2):
                    a = base + 1 + r * 20
                    faces.append((a + k, a + 20 + k, a + 20 + n, a + n))
    return np.array(points), faces, np.array(colors)


def tube(path, radii, sides=10, ring=False):
    points, faces = [], []
    n = len(path)
    up = Vector((0, 0, 1))
    for i, p in enumerate(path):
        a, b = (path[i - 1], path[(i + 1) % n]) if ring else (path[max(i - 1, 0)], path[min(i + 1, n - 1)])
        d = (b - a).normalized()
        u = d.cross(up)
        u = u.normalized() if u.length > 0.05 else Vector((1, 0, 0))
        v = d.cross(u).normalized()
        for k in range(sides):
            r = k / sides * math.tau
            points.append(p + (u * math.cos(r) + v * math.sin(r)) * radii[i])
    for i in range(n if ring else n - 1):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            c, d = ((i + 1) % n) * sides + (k + 1) % sides, ((i + 1) % n) * sides + k
            faces.append((a, d, c, b))
    if not ring:
        for i, flip in ((0, False), (n - 1, True)):
            loop = [i * sides + k for k in range(sides)]
            faces.append(tuple(loop[::-1] if flip else loop))
    return points, faces


def make_ribs(surface):
    """The pale cage in the chest: five drooping hoops on a thick spine."""
    points, faces, birth = [], [], []

    def add(p, f, when):
        base = len(points)
        points.extend(p)
        faces.extend(tuple(i + base for i in q) for q in f)
        birth.extend(when)
    spine_y = 0.78
    path = [Vector((0, spine_y + 0.10 * math.sin(k / 24 * math.pi), -0.5 + 6.75 * k / 24)) for k in range(25)]
    radii = [0.27 + 0.03 * math.cos(k * 2.1) for k in range(25)]
    for k, r in ((24, 0.14), (23, 0.31), (22, 0.36), (21, 0.29)):
        radii[k] = r
    p, f = tube(path, radii, 12)
    add(p, f, [0.02 + 0.12 * min(1.0, max(0.0, v.z / 6.3)) for v in p])
    hoops = [(5.55, 1.75, 0.92), (4.50, 2.10, 1.10), (3.45, 2.12, 1.12), (2.40, 1.95, 1.00), (1.35, 1.65, 0.86)]
    for i, (z, wide, deep) in enumerate(hoops):
        path = []
        for k in range(48):
            r = k / 48 * math.tau
            back = 0.5 - 0.5 * math.cos(r)            # 0 at the front, 1 at the spine
            x = wide * math.sin(r) * (1.0 + 0.10 * math.cos(r))
            y = spine_y - deep * (1.0 + math.cos(r))
            # from the spine it climbs a little, then droops to the front
            zz = z - 2.15 * (1 - back) ** 0.85
            # never out through the skin
            centre = Vector((0, 0.1, zz))
            out = Vector((x, y, zz)) - centre
            room = surface.cast(centre, out.normalized()) if out.length > 0.01 else None
            if room is not None:
                out *= min(1.0, max(0.2, (room - centre).length - 0.42) / out.length)
            path.append(centre + out)
        p, f = tube(path, [0.26] * 48, 12, True)
        add(p, f, [0.08 + 0.035 * i + 0.14 * (abs(v.y - spine_y) / (2 * deep)) for v in p])
    return np.array(points), faces, np.array(birth)


def make_torn(surface, joints):
    """Strips that stand off the skin; the shader tears their outer edge into flames."""
    points, faces, colors, weights, births_, rests = [], [], [], [], [], []
    ROWS = 7

    def strip(path, outs, length, seed):
        base = len(points)
        n = len(path)
        run = 0.0
        for i, (p, out) in enumerate(zip(path, outs)):
            if i:
                run += (p - path[i - 1]).length
            w, b = surface.weigh(p)
            t = i / (n - 1)
            tall = length * (0.30 + 0.70 * math.sin(math.pi * min(1.0, max(0.0, t))) ** 0.6)
            for k in range(ROWS):
                v = k / (ROWS - 1)
                q = p + out * (tall * v - 0.16)
                points.append(q)
                colors.append((min(run / 12.0, 1.0), v, seed))
                weights.append(w)
                births_.append(b + 0.02)
                rests.append(q)
        for i in range(n - 1):
            for k in range(ROWS - 1):
                a = base + i * ROWS + k
                faces.append((a, a + 1, a + ROWS + 1, a + ROWS))

    def along(line, centre_of, lift):
        path, outs = [], []
        for p in curve(line, 0.2):
            at, normal = surface.snap(p)
            path.append(at)
            c = centre_of(at)
            out = (at - c).normalized() if c is not None else normal
            outs.append((out + lift).normalized())
        return path, outs

    for arm in ARMS:
        j = joints[arm]
        a, b, c = j["UpperArm"], j["ForeArm"], j["Hand"]
        side = -1 if arm[-1] == "R" else 1
        d = (c - b).normalized()
        u = d.cross(Vector((0, -1, 0))).normalized()
        w = d.cross(u).normalized()

        def on_axis(p, s=b, e=c):
            t = max(0.0, min(1.0, (p - s).dot(e - s) / (e - s).length_squared))
            return s.lerp(e, t)
        # sleeves of flame along the forearm, on every side, leaning up the arm
        for k, (angle, tall, start, stop) in enumerate(((10, 1.9, -0.02, 1.0), (100, 1.3, 0.10, 0.96), (190, 1.75, 0.0, 1.0), (280, 1.5, 0.05, 1.0))):
            r = math.radians(angle)
            out = u * math.cos(r) + w * math.sin(r)
            line = [b.lerp(c, start + (stop - start) * i / 6) + out * 0.8 for i in range(7)]
            strip(*along(line, on_axis, d * 0.75), tall, random.random())
        # upper arm: two short ones
        d2 = (b - a).normalized()
        out = (Vector((side, 0, 0.6)) - d2 * d2.dot(Vector((side, 0, 0.6)))).normalized()
        for turn, tall in ((0, 0.85), (75, 0.6)):
            o = Quaternion(d2, math.radians(turn)) @ out
            line = [a.lerp(b, 0.02 + 0.80 * i / 5) + o * 0.9 for i in range(6)]
            strip(*along(line, lambda p: on_axis(p, a, b), -d2 * 0.5), tall, random.random())
    for side in (1, -1):
        # shoulders
        line = [Vector((side * x, y, 7.2)) for x, y in ((2.2, 0.3), (2.8, 0.25), (3.4, 0.2), (3.9, 0.2))]
        path = []
        for p in line:
            at = surface.cast(p, Vector((0, 0, -1)))
            path.append(at if at is not None else p)
        strip(*along(path, lambda p: None, Vector((side * 0.4, 0, 0.7))), 0.6, random.random())
        # the waist frays out at the ground
        for y, tall in ((-0.7, 1.0), (0.0, 1.35), (0.8, 1.0)):
            line = [Vector((side * 3.0, y, z)) for z in (-0.4, 0.3, 1.0, 1.7, 2.4)]
            path = []
            for p in line:
                at = surface.cast(p + Vector((side * 3, 0, 0)), Vector((-side, 0, 0)))
                path.append(at if at is not None and abs(at.x) < 3 else surface.snap(p)[0])
            strip(*along(path, lambda p: Vector((0, p.y, p.z)), Vector((0, 0, 0.5))), tall, random.random())
    # the little curl on the crown of the head
    line = [CHIN + Vector((0.0, y, 5)) for y in (-0.95, -0.7, -0.45, -0.2)]
    path = [surface.cast(p, Vector((0, 0, -1))) for p in line]
    strip(*along(path, lambda p: None, Vector((0, -0.1, 0.4))), 0.75, random.random())
    return np.array(points), faces, np.array(colors), np.array(weights), np.array(births_), np.array(rests)


def make_motes(points, weights, count=700):
    """Little squares waiting on the skin; the shader lets them fly where the giant burns away."""
    pick = np.random.choice(len(points), count, replace=False)
    corners = ((0, 0), (1, 0), (1, 1), (0, 1))
    p = np.repeat(points[pick], 4, axis=0)
    c = np.array([(a, b, own) for own in np.random.random(count) for a, b in corners])
    return p, [tuple(range(i * 4, i * 4 + 4)) for i in range(count)], c, np.repeat(weights[pick], 4, axis=0)


BLADE_LONG = 7.6


def make_blade():
    """One tall curved flame. The hilt is at zero, +Z along it, the curve swings to -Y (its cutting side)."""
    points, faces, colors = [], [], []
    N, M = 44, 9
    for i in range(N + 1):
        t = i / N
        z = -1.7 + (BLADE_LONG + 1.7) * t
        bend = -1.65 * t ** 2.1 + 0.55 * math.sin(math.pi * min(t * 1.2, 1.0))
        if t < 0.24:
            wide = 0.21 + 0.03 * math.sin(t / 0.24 * math.pi)       # the grip
        else:
            s = (t - 0.24) / 0.76
            wide = 0.21 + 0.80 * math.sin(math.pi * s ** 0.72) ** 0.9 * (1 - 0.35 * s) if s < 1 else 0.0
            wide = max(wide, 0.0) * (1 - s ** 9)
        slope = (-1.65 * 2.1 * max(t, 1e-3) ** 1.1) / BLADE_LONG
        side = Vector((0, 1, -slope)).normalized()
        thick = min(0.17, wide * 0.42 + 0.01)
        for k in range(2 * M):
            r = k / (2 * M) * math.tau
            v = math.cos(r)
            points.append(Vector((math.sin(r) * thick * (1 - v * v * 0.5), bend, z)) + side * v * max(wide, 0.004))
            colors.append(((v + 1) / 2, t, 0))
    for i in range(N):
        for k in range(2 * M):
            a, b = i * 2 * M + k, i * 2 * M + (k + 1) % (2 * M)
            faces.append((a, a + 2 * M, b + 2 * M, b))
    faces.append(tuple(range(2 * M)))
    faces.append(tuple((N * 2 * M + k) for k in range(2 * M))[::-1])
    # the burst round the fist: one flat round sheet (COLOR.b = 1); the shader turns it to the camera and tears its rim
    base = len(points)
    centre = Vector((0, 0.16, 0.75))
    points.append(centre)
    colors.append((0.0, 0.15, 1))
    for ring in range(1, 5):
        for k in range(28):
            r = k / 28 * math.tau
            points.append(centre + Vector((0, math.cos(r), math.sin(r))) * 2.1 * ring / 4)
            colors.append((ring / 4, 0.15, 1))
    for k in range(28):
        n = (k + 1) % 28
        faces.append((base, base + 1 + k, base + 1 + n))
        for ring in range(3):
            a = base + 1 + ring * 28
            faces.append((a + k, a + 28 + k, a + 28 + n, a + n))
    return np.array(points), faces, np.array(colors)


# ------------------------------------------------------------------ poses


def turn_bone(rig, name, matrix3):
    """Turns a bone so that its axes are those of matrix3 (giant directions); its place stays its parent's business."""
    bone = rig.pose.bones[name]
    bpy.context.view_layer.update()
    m = matrix3.to_4x4()
    m.translation = bone.matrix.translation
    bone.matrix = m
    bpy.context.view_layer.update()


def aim(rig, name, way, like=None):
    """Points a bone along `way` with as little twist as possible."""
    bone = rig.pose.bones[name]
    bpy.context.view_layer.update()
    now = bone.matrix.to_3x3().normalized()
    turn = (now @ Vector((0, 1, 0))).rotation_difference(Vector(way).normalized())
    turn_bone(rig, name, turn.to_matrix() @ now)


def curl(rig, arm, amounts, thumb=(20, 25, 30)):
    """Bends fingers towards the palm: one number per finger (index..little), 0 straight, 1 a fist."""
    for f, amount in zip(FINGERS[1:], amounts):
        for i, full in enumerate((78, 95, 62)):
            b = rig.pose.bones[f"{arm}_{f}{i + 1}"]
            b.rotation_mode = "QUATERNION"
            # bone z points out of the palm, so a bend towards it turns around x
            b.rotation_quaternion = Quaternion((1, 0, 0), math.radians(full * amount))
    for i, full in enumerate(thumb):
        b = rig.pose.bones[f"{arm}_Thumb{i + 1}"]
        b.rotation_mode = "QUATERNION"
        b.rotation_quaternion = Quaternion((1, 0, 0), math.radians(full))


def grip(rig, arm, blade_way, fore_weight=0.35):
    """Turns the hand so that the blade in its fist points along blade_way, the hand staying near the forearm's line."""
    hand, blade = rig.pose.bones[arm + "_Hand"], rig.pose.bones[arm + "_Blade"]
    bpy.context.view_layer.update()
    turn = (blade.matrix.to_3x3() @ Vector((0, 1, 0))).normalized().rotation_difference(Vector(blade_way).normalized())
    turn_bone(rig, arm + "_Hand", turn.to_matrix() @ hand.matrix.to_3x3().normalized())


def mirror(v):
    return Vector((-v[0], v[1], v[2]))


def reset(rig):
    for b in rig.pose.bones:
        b.rotation_mode = "QUATERNION"
        b.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()


def pose_ready(rig):
    """Four blades raised at the enemy (-Y)."""
    reset(rig)
    rig.pose.bones["Head"].rotation_quaternion = Quaternion((1, 0, 0), math.radians(7))
    table = {
        # upper arm, forearm, blade (left side; the right one is mirrored and changed a little)
        "FrontL": ((0.86, -0.42, -0.30), (0.42, -0.88, 0.10), (0.12, -0.55, 0.82)),
        "FrontR": ((-0.90, -0.30, -0.22), (-0.30, -0.80, 0.46), (0.10, -0.42, 0.90)),
        "BackL": ((0.86, 0.10, 0.46), (0.38, -0.22, 0.90), (0.42, -0.60, 0.68)),
        "BackR": ((-0.88, 0.12, 0.40), (-0.46, -0.10, 0.88), (-0.52, -0.52, 0.68)),
    }
    for arm, (upper, fore, blade) in table.items():
        rig.pose.bones[arm + "_Shoulder"].rotation_quaternion = Quaternion((1, 0, 0), 0)
        aim(rig, arm + "_UpperArm", upper)
        aim(rig, arm + "_ForeArm", fore)
        curl(rig, arm, (1, 1, 1, 1), (35, 45, 40))
        grip(rig, arm, blade)


def pose_sign(rig):
    """The second reference picture: forearms straight up, hand signs, the head turned to show both faces."""
    reset(rig)
    rig.pose.bones["Head"].rotation_quaternion = Quaternion((0, 1, 0), math.radians(90))
    for arm, side in (("FrontL", 1), ("FrontR", -1)):
        aim(rig, arm + "_UpperArm", (side * 0.97, -0.10, -0.24))
        aim(rig, arm + "_ForeArm", (side * 0.05, -0.12, 1.0))
        aim(rig, arm + "_Hand", (side * -0.03, -0.02, 1.0))
    curl(rig, "FrontR", (0.0, 0.0, 1.0, 1.0), (30, 40, 40))
    curl(rig, "FrontL", (0.0, 0.62, 0.62, 0.62), (25, 35, 30))
    for arm, side in (("BackL", 1), ("BackR", -1)):
        aim(rig, arm + "_UpperArm", (side * 0.95, 0.25, -0.35))
        aim(rig, arm + "_ForeArm", (side * 0.15, 0.95, -0.10))
        curl(rig, arm, (0.8, 0.8, 0.8, 0.8))


def key_all(rig, frame):
    for b in rig.pose.bones:
        b.keyframe_insert("rotation_quaternion", frame=frame)
        b.keyframe_insert("location", frame=frame)


def make_clips(rig):
    """hover: the ready pose, breathing for four seconds. sign: the hand signs, held."""
    scene = bpy.context.scene
    scene.render.fps = 30
    rig.animation_data_create()
    for name, pose, length, sway in (("hover", pose_ready, 120, 1.0), ("sign", pose_sign, 120, 0.6)):
        action = bpy.data.actions.new(name)
        rig.animation_data.action = action
        pose(rig)
        held = {b.name: b.rotation_quaternion.copy() for b in rig.pose.bones}
        for k in range(9):
            r = k / 8 * math.tau
            for b in rig.pose.bones:
                b.rotation_quaternion = held[b.name]
            breath = math.sin(r) * sway
            moves = {"Spine": 0.8, "Chest": 1.4, "Head": -1.6}
            for i, arm in enumerate(ARMS):
                moves[arm + "_UpperArm"] = 1.8 * math.sin(r + i * 0.9) / max(abs(math.sin(r)), 1e-6) * math.copysign(1, breath) if abs(breath) > 1e-6 else 0
            for bone, degrees in moves.items():
                b = rig.pose.bones[bone]
                amount = degrees * breath if not bone.endswith("_UpperArm") else 1.8 * sway * math.sin(r + ARMS.index(bone.split("_")[0]) * 0.9)
                b.rotation_quaternion = held[bone] @ Quaternion((1, 0, 0), math.radians(amount))
            key_all(rig, 1 + k * length // 8)
        track = rig.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 1, action).name = name
        track.mute = True
        rig.animation_data.action = None


# ------------------------------------------------------------------ pictures


def clay(rig, objects, joints):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 14
    scene.cycles.device = "CPU"
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.color = (0.25, 0.25, 0.28)
    glow = bpy.data.materials["Lines"]
    glow.use_nodes = True
    tree = glow.node_tree
    tree.nodes.clear()
    em, out = tree.nodes.new("ShaderNodeEmission"), tree.nodes.new("ShaderNodeOutputMaterial")
    col, mix, clear = tree.nodes.new("ShaderNodeVertexColor"), tree.nodes.new("ShaderNodeMixShader"), tree.nodes.new("ShaderNodeBsdfTransparent")
    col.layer_name = "Color"
    sep, near = tree.nodes.new("ShaderNodeSeparateColor"), tree.nodes.new("ShaderNodeMath")
    near.operation, near.inputs[1].default_value, near.inputs[2].default_value = "COMPARE", 0.5, 0.13
    em.inputs[0].default_value = (0.1, 0.5, 1, 1)
    em.inputs[1].default_value = 2
    tree.links.new(col.outputs[0], sep.inputs[0])
    tree.links.new(sep.outputs[0], near.inputs[0])
    tree.links.new(near.outputs[0], mix.inputs[0])
    tree.links.new(clear.outputs[0], mix.inputs[1])
    tree.links.new(em.outputs[0], mix.inputs[2])
    tree.links.new(mix.outputs[0], out.inputs[0])
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3
    scene.collection.objects.link(sun)
    camera = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    for name in ("Outline", "Halo", "Blade", "Torn", "Motes"):
        objects[name].hide_render = name != "Torn"
    fists = []
    for arm in ARMS:
        blade = objects["Blade"].copy()
        blade.hide_render = False
        scene.collection.objects.link(blade)
        fists.append((arm, blade))

    def shot(name, at, yaw, size, w=900, h=900, pitch=0.0):
        d = Vector((math.sin(yaw) * math.cos(pitch), -math.cos(yaw) * math.cos(pitch), math.sin(pitch)))
        camera.location = Vector(at) + d * 40
        camera.rotation_euler = (math.pi / 2 - pitch, 0, yaw)
        camera.data.type, camera.data.ortho_scale = "ORTHO", size
        sun.rotation_euler = (math.radians(50), 0, yaw - 0.8)
        scene.render.resolution_x, scene.render.resolution_y = w, h
        scene.render.filepath = os.path.join(PICTURES, name + ".png")
        bpy.ops.render.render(write_still=True)
    rig.animation_data.action = None
    reset(rig)
    for _, blade in fists:
        blade.hide_render = True
    objects["Torn"].hide_render = True
    shot("c_rest_front", (0, 0, 5.6), 0, 14)
    shot("c_rest_back", (0, 0, 5.6), math.pi, 14)
    shot("c_head_front", (0, 0, 9.0), 0.45, 6.4)
    shot("c_head_side", (0, 0, 9.0), math.pi / 2, 6.4)
    pose_ready(rig)
    for arm, blade in fists:
        blade.hide_render = False
        blade.matrix_world = rig.pose.bones[arm + "_Blade"].matrix @ Matrix.Rotation(-math.pi / 2, 4, "X")
    objects["Torn"].hide_render = False
    shot("c_ready_front", (0, 0, 7), 0.35, 20)
    shot("c_ready_back", (0, 0, 7), math.pi + 0.5, 20)
    shot("c_fist", tuple(rig.pose.bones["FrontR_Hand"].matrix.translation), -0.5, 5)
    shot("c_armpit", (3.6, 0.6, 5.2), math.pi - 0.4, 7)
    pose_sign(rig)
    for _, blade in fists:
        blade.hide_render = True
    shot("c_sign_front", (0, 0, 6.2), 0, 14)
    shot("c_sign_hand", tuple(rig.pose.bones["FrontL_Hand"].matrix.translation + Vector((0, 0, 0.8))), 0, 5)
    reset(rig)


# ------------------------------------------------------------------ all together


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    fine = base_mesh(2)
    base_points, base_tris = coords(fine), triangles(fine)
    warped = heroic(base_points)
    fingers = find_fingers(base_points, base_tris)
    rig, joints = make_rig(fingers)
    big = np.stack([warped[:, 0] * SCALE, warped[:, 1] * SCALE, (warped[:, 2] - CUT) * SCALE], axis=1)

    raw, quads = build_skin(rig, joints, base_points, base_tris, warped)
    raw, _ = relax(raw, quads, 6)

    def near_shoulders(points, full, none):
        far = np.min([np.linalg.norm(points - np.array(joints[a]["UpperArm"]), axis=1) for a in ARMS], axis=0)
        return step(none, full, far)
    raw, _ = relax(raw, quads, 30, True, near_shoulders(raw, 2.0, 3.0))
    # a small copy of the same body for the automatic weights
    low = base_mesh(1)
    low_points, low_tris = coords(low), triangles(low)
    low_warp = heroic(low_points)
    low_big = np.stack([low_warp[:, 0] * SCALE, low_warp[:, 1] * SCALE, (low_warp[:, 2] - CUT) * SCALE], axis=1)

    layers = {}
    for name, count in (("Body", SKIN_TRIS), ("Outline", OUTLINE_TRIS), ("Halo", HALO_TRIS)):
        source = raw
        if name == "Halo":
            source, _ = relax(raw, quads, 40, False)
        points, tris = decimated(source, quads, count)
        names, weights = skin_weights(rig, joints, points, low_big, low_tris, low_points)
        edges = np.unique(np.sort(np.concatenate([tris[:, [i, (i + 1) % 3]] for i in range(3)]), axis=1), axis=0)
        weights = smooth_weights(weights, edges, 3)
        rounds = {"Body": 45, "Outline": 28, "Halo": 12}[name]
        weights = four_best(smooth_weights(weights, edges, rounds, near_shoulders(points, 2.2, 3.4)))
        layers[name] = (points, tris, weights, births(points, names, weights, joints))
        print("LAYER", name, len(points), "points", len(tris), "triangles", points.min(0).round(2), points.max(0).round(2))
    objects = {}
    for name, (points, tris, weights, birth) in layers.items():
        objects[name] = make_object(name, points, tris, names, weights, points, birth, None, rig)

    points, tris, weights, birth = layers["Body"]
    surface = Surface(points, tris, weights, birth)
    lines = draw_lines(surface, joints, base_points, base_tris, warped)
    p = np.array([tuple(v) for v in lines.points])
    objects["Lines"] = make_object("Lines", p, lines.faces, names, four_best(np.array(lines.weights)), p,
                                   np.array(lines.births), np.array(lines.colors), rig)
    p, f, c = make_eyes(surface)
    w = np.zeros((len(p), len(names)))
    w[:, names.index("Head")] = 1
    objects["Eyes"] = make_object("Eyes", p, f, names, w, p, np.full(len(p), 0.66), c, rig)
    p, f, b = make_ribs(surface)
    w = np.zeros((len(p), len(names)))
    h = p[:, 2]
    w[:, names.index("Hips")] = 1 - step(1.2, 2.4, h)
    w[:, names.index("Chest")] = step(3.0, 4.4, h)
    w[:, names.index("Spine")] = 1 - w[:, names.index("Hips")] - w[:, names.index("Chest")]
    objects["Ribs"] = make_object("Ribs", p, f, names, w, p, b, None, rig)
    p, f, c, w, b, r = make_torn(surface, joints)
    objects["Torn"] = make_object("Torn", p, f, names, four_best(w), r, b, c, rig)
    p, f, c, w = make_motes(*layers["Body"][0::2][:2])
    objects["Motes"] = make_object("Motes", p, f, names, w, p, np.zeros(len(p)), c, rig)
    p, f, c = make_blade()
    objects["Blade"] = make_object("Blade", p, f, names, None, p, 0.90 + 0.10 * c[:, 1], c, rig)
    for name, ob in objects.items():
        print("TRIANGLES", name, sum(len(q.vertices) - 2 for q in ob.data.polygons) * (4 if name == "Blade" else 1))

    make_clips(rig)
    if "--render" in sys.argv:
        clay(rig, objects, joints)
    reset(rig)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for ob in objects.values():
        ob.hide_render = False
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_animations=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_yup=True,
                              export_def_bones=False, export_vertex_color="ACTIVE", export_tangents=False)
    print("WROTE", OUT, os.path.getsize(OUT), "peak memory MB", resource.getrusage(resource.RUSAGE_SELF).ru_maxrss // 1024)


main()
