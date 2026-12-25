"""Builds the Ashen Warden, our own four-armed guardian spirit, for Madara's heavy attack.

    tools/blender/run_blender.sh assets/props/madara_warden/make_warden.py [-- --render]

An ember-red and dark-bronze spirit in smooth layered plate: a blank mask with one upright glowing slit under a
single crescent crest, hanging armour slabs that fade into smoke where legs would be, four straight cleavers.
It writes
- assets/props/madara_warden/madara_warden.glb   the parts, each at its own zero point,
- pipeline/madara/work/warden_rig.json           where each part hangs and the poses of every clip,
and with --render two pictures in trash/madara_warden/. Then make_warden_props.gd (beside this file) makes the
game's prop scenes from the two files. Look numbers only, nothing here is gameplay.

All numbers are metres in the game's directions: +Y up, +Z to the enemy, +X the giant's own left. The giant's
zero point is on the floor under its middle.
"""
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT = os.path.abspath("assets/props/madara_warden/madara_warden.glb")
RIG = os.path.abspath("pipeline/madara/work/warden_rig.json")
PICTURES = os.path.abspath("trash/madara_warden")
HERO_GLB = os.path.abspath("inbox/madara/madara.glb")

BEHIND_HERO = 2.8      # the giant's middle stands this far behind Madara
ENEMY_AT = 11.5        # the enemy stands this far in front of Madara in a normal fight
AHEAD = BEHIND_HERO + ENEMY_AT
UPPER_ARM, FORE_ARM = 3.0, 2.8
HILT = 0.45            # from the middle of the fist to where the blade starts
POISED_BLADE = 7.5

# material name: core colour, rim colour, core alpha, rim alpha, glow, dissolve (nothing below, whole above).
# make_warden_props.gd has the same table for the game.
MATERIALS = {
    "plate": ((0.19, 0.070, 0.045), (0.95, 0.30, 0.07), 0.94, 0.98, 1.0, None),
    "skirt": ((0.19, 0.070, 0.045), (1.0, 0.36, 0.08), 0.90, 0.98, 1.0, (1.0, 3.9)),
    "trim": ((0.56, 0.28, 0.11), (0.98, 0.62, 0.24), 0.97, 1.0, 1.1, None),
    "skirt_trim": ((0.56, 0.28, 0.11), (0.98, 0.62, 0.24), 0.95, 1.0, 1.1, (1.1, 4.0)),
    "mask": ((0.50, 0.41, 0.34), (1.0, 0.62, 0.36), 0.98, 1.0, 1.0, None),
    "ember": ((0.62, 0.07, 0.02), (1.0, 0.48, 0.10), 0.42, 0.88, 1.05, None),
    "glow": ((1.0, 0.56, 0.12), (1.0, 0.88, 0.50), 1.0, 1.0, 1.6, None),
    "flame": ((1.0, 0.27, 0.02), (0.75, 0.05, 0.0), 0.55, 0.0, 1.2, None),
    "smoke": ((0.10, 0.045, 0.04), (0.20, 0.05, 0.02), 0.45, 0.0, 1.0, None),
}
SEE_THROUGH = ("ember", "flame", "smoke")

# ---------------------------------------------------------------- geometry helpers


def bl(p):
    """Game directions to Blender's (Z up); the glb export turns them back."""
    return Vector((p[0], -p[2], p[1]))


def unit(v):
    return Vector(v).normalized()


def lerp(a, b, t):
    return a + (b - a) * t


class Part:
    """One mesh of the glb, built from simple solids and curved plates."""

    def __init__(self, name):
        self.name, self.verts, self.faces, self.mats = name, [], [], []

    def add(self, verts, faces, mats):
        base = len(self.verts)
        self.verts += [Vector(v) for v in verts]
        self.faces += [[base + i for i in f] for f in faces]
        self.mats += [mats] * len(faces) if isinstance(mats, str) else list(mats)

    def tube(self, points, radii, mat, sides=12, closed_ends=True, squash=(1.0, 1.0), loop=False):
        points = [Vector(p) for p in points]
        n = len(points)
        verts, faces = [], []
        side = None
        for i, p in enumerate(points):
            before, after = points[(i - 1) % n if loop else max(i - 1, 0)], points[(i + 1) % n if loop else min(i + 1, n - 1)]
            ahead = (after - before).normalized()
            if side is None:
                side = ahead.orthogonal().normalized()
            side = (side - ahead * side.dot(ahead)).normalized()
            other = ahead.cross(side)
            for k in range(sides):
                a = math.tau * k / sides
                verts.append(p + side * math.cos(a) * radii[i] * squash[0] + other * math.sin(a) * radii[i] * squash[1])
        for i in range(n if loop else n - 1):
            j = (i + 1) % n
            for k in range(sides):
                a, b = i * sides + k, i * sides + (k + 1) % sides
                c, d = j * sides + (k + 1) % sides, j * sides + k
                faces.append([a, b, c, d])
        if closed_ends and not loop:
            faces.append([k for k in range(sides)][::-1])
            faces.append([(n - 1) * sides + k for k in range(sides)])
        self.add(verts, faces, mat)

    def ball(self, centre, size, mat, subdivisions=3, turn=None):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=1.0)
        turn = turn or Matrix.Identity(3)
        verts = [Vector(centre) + turn @ Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) for v in bm.verts]
        faces = [[v.index for v in f.verts] for f in bm.faces]
        bm.free()
        self.add(verts, faces, mat)

    def plate(self, surface, mat, inside, thick=0.14, trim="trim", edge=0.06, nu=16, nv=6):
        """A curved armour plate. `surface(u, v)` (both 0..1) is its outer face, `inside` a point behind it;
        a raised rim of `trim` runs round its border."""
        inside = Vector(inside)
        outer = [[Vector(surface(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
        verts, faces = [], []
        for row in outer:
            verts += row
        for j in range(nv + 1):
            for i in range(nu + 1):
                p = outer[j][i]
                verts.append(p + (inside - p).normalized() * thick)
        w, back = nu + 1, (nu + 1) * (nv + 1)
        for j in range(nv):
            for i in range(nu):
                a = j * w + i
                faces.append([a, a + 1, a + w + 1, a + w])
                faces.append([back + a, back + a + w, back + a + w + 1, back + a + 1])
        border = ([i for i in range(nu)] + [j * w + nu for j in range(nv)]
                  + [nv * w + i for i in range(nu, 0, -1)] + [j * w for j in range(nv, 0, -1)])
        for k, a in enumerate(border):
            b = border[(k + 1) % len(border)]
            faces.append([a, b, back + b, back + a])
        self.add(verts, faces, mat)
        if trim:
            points = []
            for a in border:
                if not points or (verts[a] - points[-1]).length > 0.02:
                    points.append(verts[a])
            self.tube(points, [edge] * len(points), trim, 6, loop=True)

    def make(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([bl(v) for v in self.verts], [], self.faces)
        names = list(dict.fromkeys(self.mats))
        for name in names:
            mesh.materials.append(material(name))
        for polygon, name in zip(mesh.polygons, self.mats):
            polygon.material_index = names.index(name)
            polygon.use_smooth = True
        mesh.update()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        mesh.set_sharp_from_angle(angle=math.radians(42))
        return bpy.data.objects.new(self.name, mesh)


def material(name):
    """A look close to the game's shader, for the pictures."""
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    core, rim, core_alpha, rim_alpha, strength, dissolve = MATERIALS[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    tree = mat.node_tree
    tree.nodes.clear()
    new, link = tree.nodes.new, tree.links.new

    def math_node(operation, a, b=None):
        node = new("ShaderNodeMath")
        node.operation = operation
        for socket, value in zip(node.inputs, (a, b)):
            if value is None:
                continue
            if isinstance(value, (int, float)):
                socket.default_value = value
            else:
                link(value, socket)
        return node.outputs[0]

    def linear(c):
        return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c)

    geometry = new("ShaderNodeNewGeometry")
    facing = new("ShaderNodeLayerWeight")
    facing.inputs["Blend"].default_value = 0.5
    edge = math_node("POWER", facing.outputs["Facing"], 2.2)
    light = new("ShaderNodeVectorMath")
    light.operation = "DOT_PRODUCT"
    link(geometry.outputs["Normal"], light.inputs[0])
    light.inputs[1].default_value = bl(unit((-0.45, 0.7, 0.55)))
    tone = new("ShaderNodeMapRange")
    tone.interpolation_type = "SMOOTHSTEP"
    for socket, value in (("From Min", -0.25), ("From Max", 0.85), ("To Min", 0.22), ("To Max", 1.9)):
        tone.inputs[socket].default_value = value
    link(light.outputs["Value"], tone.inputs["Value"])
    lit = new("ShaderNodeVectorMath")
    lit.operation = "SCALE"
    lit.inputs[0].default_value = linear(core)
    if name in ("glow",) + SEE_THROUGH:
        lit.inputs["Scale"].default_value = 1.0
    else:
        link(tone.outputs["Result"], lit.inputs["Scale"])
    shade = new("ShaderNodeMix")
    shade.data_type = "RGBA"
    link(edge, shade.inputs[0])
    link(lit.outputs[0], shade.inputs[6])
    shade.inputs[7].default_value = (*linear(rim), 1)
    glow = new("ShaderNodeEmission")
    link(shade.outputs[2], glow.inputs["Color"])
    glow.inputs["Strength"].default_value = strength
    alpha = math_node("ADD", core_alpha, math_node("MULTIPLY", edge, rim_alpha - core_alpha))
    if dissolve:
        place_of = new("ShaderNodeTexCoord")
        split = new("ShaderNodeSeparateXYZ")
        link(place_of.outputs["Object"], split.inputs[0])
        noise = new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 1.6
        link(place_of.outputs["Object"], noise.inputs["Vector"])
        height = math_node("ADD", split.outputs["Z"], math_node("MULTIPLY", math_node("SUBTRACT", noise.outputs["Fac"], 0.5), 3.0))
        keep = new("ShaderNodeMapRange")
        keep.interpolation_type = "SMOOTHSTEP"
        keep.inputs["From Min"].default_value = dissolve[0]
        keep.inputs["From Max"].default_value = dissolve[1]
        link(height, keep.inputs["Value"])
        alpha = math_node("MULTIPLY", alpha, keep.outputs["Result"])
    mix = new("ShaderNodeMixShader")
    clear = new("ShaderNodeBsdfTransparent")
    out = new("ShaderNodeOutputMaterial")
    link(alpha, mix.inputs["Fac"])
    link(clear.outputs[0], mix.inputs[1])
    link(glow.outputs[0], mix.inputs[2])
    link(mix.outputs[0], out.inputs["Surface"])
    if hasattr(mat, "surface_render_method"):
        mat.surface_render_method = "BLENDED" if name in SEE_THROUGH else "DITHERED"
        mat.use_transparency_overlap = False
    else:
        mat.blend_method = "BLEND" if name in SEE_THROUGH else "HASHED"
        mat.show_transparent_back = False
    mat.use_backface_culling = True
    return mat


# ---------------------------------------------------------------- the body

def band(a0, a1, low, high, rx, rz, z=0.0, dip=0.0):
    """A surface wrapped round the body from angle a0 to a1 (0 = the front). `low`/`high` are heights, `rx`/`rz`
    the half widths as (at the low edge, at the high edge); `dip` pulls both edges down in front."""
    def surface(u, v):
        a = math.radians(lerp(a0, a1, u))
        down = dip * max(0.0, math.cos(a)) ** 3
        swell = math.sin(v * math.pi) * 0.12
        return ((lerp(*rx, v) + swell) * math.sin(a), lerp(low, high, v) - down, z + (lerp(*rz, v) + swell) * math.cos(a))
    return surface


def core():
    """The spirit under the plate: a smooth column of ember light."""
    part = Part("body_core")
    part.tube([(0, 2.6, -0.5), (0, 3.8, -0.45), (0, 5.2, -0.3), (0, 6.4, -0.25), (0, 7.8, -0.15), (0, 8.8, -0.15), (0, 9.5, -0.1)],
              [0.25, 0.85, 1.05, 1.0, 1.55, 1.45, 0.6], "ember", 24, True, (1.0, 0.68))
    return part


def torso():
    part = Part("body_torso")
    middle = (0, 8.3, -0.2)
    # one closed breastplate and backplate
    part.plate(band(-92, 92, 7.55, 9.2, (1.6, 2.3), (1.25, 1.02), -0.1, 0.5), "plate", middle, 0.2, edge=0.085, nu=24)
    part.plate(band(100, 260, 7.2, 9.3, (1.5, 2.15), (1.1, 1.0), -0.15), "plate", middle, 0.2, nu=20)
    # a second, smaller layer over the breast, coming to a point, with a round ember stone
    def keel(u, v):
        x = (u - 0.5) * 2.0
        y = lerp(7.45 + 0.75 * abs(x), 8.95 - 0.1 * abs(x), v)
        return (x * lerp(0.7, 1.45, v), y, 1.42 - 0.34 * x * x - 0.17 * v)
    part.plate(keel, "plate", (0, 8.2, -0.5), 0.16, edge=0.07)
    part.ball((0, 8.35, 1.36), (0.27, 0.27, 0.16), "trim")
    part.ball((0, 8.35, 1.48), (0.17, 0.17, 0.11), "glow")
    # three overlapping belly lames, each dipping to a point in front
    for low, wide, deep in ((6.85, 1.45, 1.12), (6.2, 1.32, 1.04), (5.55, 1.22, 0.98)):
        part.plate(band(-125, 125, low, low + 0.62, (wide * 0.94, wide), (deep * 0.96, deep), -0.15, 0.42), "plate", (0, low + 0.3, -0.3), 0.14, nu=24, nv=4)
    # the belt and its boss
    part.plate(band(-180, 180, 4.85, 5.4, (1.45, 1.35), (1.14, 1.04), -0.2), "trim", (0, 5.1, -0.3), 0.14, "plate", nu=40, nv=3)
    part.ball((0, 5.1, 1.0), (0.42, 0.42, 0.2), "plate")
    part.ball((0, 5.1, 1.16), (0.2, 0.26, 0.12), "glow")
    return part


def dome(centre, radius, turn, open_from, open_to, lat_from, lat_to):
    """A patch of a squashed ball: longitude round its own up axis, latitude up from its equator."""
    centre = Vector(centre)

    def surface(u, v):
        a, b = math.radians(lerp(open_from, open_to, u)), math.radians(lerp(lat_from, lat_to, v))
        local = Vector((radius[0] * math.cos(b) * math.sin(a), radius[1] * math.sin(b), radius[2] * math.cos(b) * math.cos(a)))
        return centre + turn @ local
    return surface


def mantle():
    """The collar and the layered shoulder shells over all four shoulders."""
    part = Part("body_mantle")
    part.plate(band(-180, 180, 9.02, 9.72, (1.62, 0.78), (1.08, 0.7), -0.1, 0.3), "plate", (0, 9.0, -0.1), 0.16, nu=40, nv=4)
    for side in (1, -1):
        # upper shoulders: three solid shells, each lower and further out, tipping down
        for i, (x, y, size, tip) in enumerate([(2.45, 9.25, 1.45, 14), (3.05, 8.95, 1.20, 34), (3.48, 8.50, 0.95, 55)]):
            turn = Matrix.Rotation(math.radians(-side * tip), 3, "Z")
            centre = Vector((side * x, y, -0.05))
            part.plate(dome(centre, (size, size * 0.74, size * 1.08), turn, side * -35, side * 215, 4, 87), "plate",
                       centre - turn @ Vector((0, size * 0.3, 0)), 0.16, edge=0.085, nu=30, nv=8)
        part.ball((side * 2.45, 10.32, -0.05), (0.26, 0.18, 0.34), "trim")
        # lower shoulders: two smaller shells
        for x, y, size, tip in ((2.15, 6.85, 0.74, 30), (2.5, 6.55, 0.62, 52)):
            turn = Matrix.Rotation(math.radians(-side * tip), 3, "Z")
            centre = Vector((side * x, y, 0.3))
            part.plate(dome(centre, (size, size * 0.72, size * 1.12), turn, -180, 180, 10, 80), "plate",
                       centre - turn @ Vector((0, size * 0.3, 0)), 0.12, edge=0.055, nu=28, nv=4)
        # what holds the lower shoulders to the body
        part.tube([(side * 0.9, 6.6, -0.2), (side * 1.7, 6.6, 0.1), (side * 2.3, 6.55, 0.35)], [0.55, 0.45, 0.4], "ember", 14)
        part.tube([(side * 1.3, 8.8, -0.2), (side * 2.0, 8.9, -0.05), (side * 2.55, 8.85, 0.0)], [0.6, 0.55, 0.5], "ember", 14)
    return part


HEAD = Vector((0, 10.55, -0.05))


def head():
    """A smooth closed helm with a layered neck guard."""
    part = Part("body_head")
    part.tube([(0, 9.35, -0.15), (0, 9.95, -0.1), (0, 10.3, -0.05)], [0.55, 0.45, 0.5], "ember", 18)
    # crown of the helm, then its sides and back coming lower, the front left open for the mask
    part.plate(dome(HEAD, (0.95, 1.05, 1.0), Matrix.Identity(3), -180, 180, 34, 88), "plate", HEAD, 0.14, edge=0.06, nu=40, nv=8)
    part.plate(dome(HEAD, (0.94, 1.02, 0.98), Matrix.Identity(3), 46, 314, -30, 36), "plate", HEAD, 0.14, edge=0.06, nu=30, nv=8)
    for low, out in ((9.85, 1.15), (9.45, 1.34)):
        part.plate(band(70, 290, low, low + 0.5, (out + 0.12, out - 0.12), (out + 0.05, out - 0.18), -0.08), "plate", (0, low + 0.4, -0.1), 0.1,
                   edge=0.05, nu=24, nv=3)
    # one ridge from brow to nape
    ridge = [HEAD + Vector((0, math.sin(a) * 1.07, math.cos(a) * 1.02)) for a in (math.radians(d) for d in range(38, 171, 12))]
    part.tube(ridge, [0.11] * len(ridge), "trim", 8)
    return part


def mask():
    """The blank face, its one upright slit, and the crescent crest."""
    part = Part("body_mask")

    def face_at(x, y):
        """The front of the mask at (x across -1..1, height y)."""
        v = (y - 9.75) / 1.45
        half = 0.62 * (0.30 + 0.70 * math.sin(min(1.0, max(0.0, v * 0.80 + 0.08)) * math.pi * 0.62))
        z = 0.72 + 0.42 * math.cos(x * 1.15) - 0.16 * (2.0 * v - 1.1) ** 2
        return Vector((x * half, y, z))

    part.plate(lambda u, v: face_at(u * 2 - 1, lerp(9.75, 11.2, v)), "mask", (0, 10.5, 0.0), 0.14, edge=0.055, nu=20, nv=16)
    # the slit: a long thin diamond standing off the face, in a dark bronze seam
    for mat, wide, lift in (("plate", 0.13, 0.03), ("glow", 0.065, 0.075)):
        def slit(u, v, wide=wide, lift=lift):
            y = lerp(9.93, 11.05, v)
            half = wide * (0.12 + math.sin(v * math.pi) ** 0.6)
            p = face_at(0, y)
            return (lerp(-half, half, u), y, p.z + lift - abs(u - 0.5) * 0.05)
        part.plate(slit, mat, (0, 10.5, 0.0), 0.06, None, nu=4, nv=12)

    # the crest: one crescent, horns up, standing on the brow
    centre, radius = Vector((0, 12.75, 0.55)), 1.42

    def crescent(u, v):
        a = math.radians(lerp(155, 385, u))
        thick = 0.05 + 0.5 * math.sin(u * math.pi) ** 1.3
        r = radius - thick * (1.0 - v)
        return (centre.x + r * math.cos(a), centre.y + r * math.sin(a), centre.z - 0.35 * math.cos(a) ** 2 + 0.06 * math.sin(v * math.pi))

    part.plate(crescent, "trim", (0, 12.0, -1.5), 0.13, None, nu=40, nv=4)
    rim = [Vector(crescent(i / 40, 0)) + Vector((0, 0, 0.0)) for i in range(41)]
    part.tube(rim, [0.012 + 0.045 * math.sin(i / 40 * math.pi) for i in range(41)], "glow", 6)
    part.tube([(0, 11.0, 1.05), (0, 11.4, 0.85), (0, 11.55, 0.5)], [0.17, 0.2, 0.14], "plate", 10)
    return part


def enlarged(part, about=Vector((0, 9.6, -0.05)), by=1.18):
    part.verts = [about + (v - about) * by for v in part.verts]
    return part


def skirt():
    """Hanging slabs of armour in place of legs, burning away towards the floor."""
    part = Part("body_skirt")
    for i in range(10):
        a = -180 + 18 + i * 36
        front = math.cos(math.radians(a)) > 0.7
        # an upper lame, then a long slab ending in a point, overlapping it from below
        for top, low, out_top, out_low, wide, point in ((5.05, 3.95, 1.42, 1.85, 17.0, 0.12),
                                                       (4.25, 2.3 if front else (1.0 if i % 2 else 1.5), 1.70, 2.45 if not front else 2.1, 15.5, 0.55)):
            def slab(u, v, a=a, top=top, low=low, out_top=out_top, out_low=out_low, wide=wide, point=point):
                x = u * 2 - 1
                t = 1.0 - v                                    # 0 at the top, 1 at the hem
                angle = math.radians(a + x * wide * (1.0 - 0.2 * t))
                out = lerp(out_top, out_low, t ** 1.4) + 0.1 * (1.0 - x * x)
                y = lerp(top, low, t * (1.0 - point * abs(x) ** 1.5))
                return (out * math.sin(angle), y, -0.3 + out * 0.82 * math.cos(angle))
            part.plate(slab, "skirt", (0, top - 0.5, -0.3), 0.13, "skirt_trim", 0.055, nu=10, nv=8)
    return part


def smoke():
    """Soft dark smoke, thin tongues of fire and rising sparks under and around the skirt."""
    part = Part("body_smoke")
    random.seed(7)
    for i in range(30):
        a = math.tau * i / 30 + random.uniform(-0.1, 0.1)
        r = random.uniform(0.5, 2.2)
        mat = "smoke" if i % 5 < 3 else "flame"
        base = Vector((math.sin(a) * r, 0.0, math.cos(a) * r * 0.75 - 0.3))
        height = random.uniform(2.0, 4.0) if mat == "smoke" else random.uniform(1.4, 3.4)
        if base.z > 0.7:    # the front stays low, so Madara is not inside it
            height *= 0.55
        swirl = Vector((math.cos(a), 0, -math.sin(a))) * (0.45 if i % 2 else -0.45)
        points = [base + Vector((0, height * up, 0)) + swirl * side for up, side in
                  ((0.0, 0.8), (0.18, 0.4), (0.36, -0.3), (0.54, -0.55), (0.72, 0.1), (0.88, 0.6), (1.04, 0.35))]
        fat = 0.62 if mat == "smoke" else 0.30
        part.tube(points, [fat * k for k in (0.45, 1.0, 0.95, 0.7, 0.45, 0.22, 0.02)], mat, 12)
    for i in range(90):
        a, r = random.uniform(0, math.tau), random.uniform(1.2, 3.3)
        spot = Vector((math.sin(a) * r, random.uniform(0.2, 5.0) ** 1.0, math.cos(a) * r * 0.8 - 0.3))
        if spot.z > 1.2 and spot.y > 2.2:
            continue
        s = random.uniform(0.025, 0.065)
        part.ball(spot, (s, s * 2.4, s), "glow", 1)
    return part


# ---------------------------------------------------------------- one arm and its cleaver (all four are this one)

def cuff(part, z0, z1, r0, r1, mat="plate", a0=-180, a1=180, edge=0.05):
    """A curved plate round a bone that lies along +Z (the angle 180 = underneath)."""
    def surface(u, v):
        a = math.radians(lerp(a0, a1, u))
        r = lerp(r0, r1, v) + 0.07 * math.sin(v * math.pi)
        return (r * math.sin(a), r * math.cos(a), lerp(z0, z1, v))
    part.plate(surface, mat, (0, 0, (z0 + z1) / 2), 0.09, edge=edge, nu=24, nv=5)


def arm_parts():
    upper, fore, hand, grip, blade = (Part(n) for n in ("arm_upper", "arm_fore", "arm_hand", "arm_grip", "arm_blade"))
    upper.tube([(0, 0, -0.1), (0, 0, 0.7), (0, 0, 1.8), (0, 0, UPPER_ARM)], [0.50, 0.55, 0.40, 0.30], "ember", 18)
    upper.ball((0, 0, 0), (0.52, 0.52, 0.52), "plate")
    cuff(upper, 0.35, 1.25, 0.66, 0.60, a0=-135, a1=135)
    cuff(upper, 1.1, 2.1, 0.62, 0.48, a0=-135, a1=135)
    cuff(upper, 2.05, 2.55, 0.50, 0.42)
    fore.ball((0, 0, 0), (0.44, 0.44, 0.44), "plate")
    for side in (1, -1):    # the round guard over the elbow
        fore.ball((side * 0.40, 0, 0), (0.13, 0.36, 0.36), "trim")
        fore.ball((side * 0.52, 0, 0), (0.07, 0.15, 0.15), "glow", 2)
    fore.tube([(0, 0, 0.1), (0, 0, 1.0), (0, 0, FORE_ARM - 0.1)], [0.33, 0.46, 0.30], "ember", 18)
    cuff(fore, 0.45, 1.25, 0.46, 0.56)
    cuff(fore, 1.05, 2.45, 0.60, 0.46)
    cuff(fore, 2.2, 2.62, 0.56, 0.62, "plate", edge=0.065)
    fore.tube([(0, 0.66, 1.1), (0, 0.61, 1.8), (0, 0.55, 2.35)], [0.04, 0.085, 0.04], "glow", 8)
    # a gauntlet closed round the handle, which lies along +Z
    hand.ball((0, 0, 0), (0.34, 0.40, 0.42), "plate")
    for i in range(4):
        z = -0.30 + i * 0.20
        hand.tube([(-0.30, -0.10, z), (-0.20, -0.36, z), (0.06, -0.44, z), (0.30, -0.28, z), (0.34, 0.02, z), (0.22, 0.24, z)],
                  [0.095] * 6, "plate", 10)
        hand.ball((0.08, -0.51, z), (0.07, 0.05, 0.07), "trim", 2)
    hand.tube([(0.30, 0.2, 0.05), (0.14, 0.40, 0.20), (-0.14, 0.36, 0.30)], [0.14, 0.12, 0.09], "plate", 10)
    hand.plate(lambda u, v: (-0.40 + 0.04 * math.sin(u * math.pi), lerp(-0.26, 0.28, u), lerp(-0.38, 0.38, v)), "plate", (0.2, 0, 0), 0.08,
               edge=0.04, nu=6, nv=6)
    grip.tube([(0, 0, -0.95), (0, 0, HILT)], [0.13, 0.13], "plate", 10)
    for z in (-0.75, -0.55):
        grip.tube([(0, 0, z), (0, 0, z + 0.07)], [0.17, 0.17], "trim", 10)
    ring = [(0, math.cos(a) * 0.24, -1.15 + math.sin(a) * 0.24) for a in (math.tau * k / 20 for k in range(20))]
    grip.tube(ring, [0.07] * 20, "trim", 8, loop=True)
    grip.plate(lambda u, v: (lerp(-0.2, 0.2, u), lerp(-0.62, 0.55, v), HILT + 0.02 - 0.05 * math.sin(v * math.pi)), "trim", (0, 0, HILT - 0.5), 0.17,
               None, nu=4, nv=6)
    cleaver(blade)
    return [upper, fore, hand, grip, blade]


def cleaver(part):
    """Straight and broad, 1 long (the game stretches it), flat towards +-X: a straight back at +Y, the cutting
    edge at -Y widening towards a clipped tip."""
    # z along the blade, back (y), edge (y)
    sections = [(0.0, 0.26, -0.34), (0.035, 0.40, -0.46), (0.25, 0.40, -0.52), (0.55, 0.40, -0.60),
                (0.80, 0.40, -0.68), (0.88, 0.40, -0.70), (0.93, 0.34, -0.66), (1.0, 0.04, -0.46)]
    verts, faces, mats = [], [], []
    for z, back, edge in sections:
        verts += [(0.055, back, z), (0.09, back - 0.13, z), (0.075, edge + 0.22, z), (0.0, edge, z),
                  (-0.075, edge + 0.22, z), (-0.09, back - 0.13, z), (-0.055, back, z)]
    n = 7
    looks = ["trim", "plate", "glow", "glow", "plate", "trim", "trim"]
    for i in range(len(sections) - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            faces.append([a, b, b + n, a + n])
            mats.append(looks[k])
    faces += [list(range(n))[::-1], [(len(sections) - 1) * n + k for k in range(n)]]
    mats += ["trim", "glow"]
    part.add(verts, faces, mats)
    # an ember line down each flat
    for side in (1, -1):
        part.tube([(side * 0.09, 0.08, 0.07), (side * 0.09, 0.08, 0.42), (side * 0.09, 0.08, 0.78)], [0.008, 0.035, 0.008], "glow", 6)


# ---------------------------------------------------------------- poses

def facing(direction):
    """The turn that points a part's +Z along `direction`, its flat sides kept left and right (no flip overhead)."""
    z = unit(direction)
    side = Vector((1, 0, 0))
    y = z.cross(side).normalized()
    x = y.cross(z).normalized()
    return Matrix((x, y, z)).transposed()


def pose(upper, fore, blade, length, wide=1.0, grow=1.0):
    return dict(upper=unit(upper), fore=unit(fore), blade=unit(blade), length=length, wide=wide, grow=grow)


def strike_end(shoulder, size, target, over, wide=1.0):
    """The arm and blade at the moment of the blow: the blade crosses `target` and ends `over` metres past it."""
    to = unit(Vector(target) - shoulder)
    upper = unit(to + Vector((0.0, 0.50, 0.0)))
    fore = unit(to + Vector((0.0, 0.22, 0.0)))
    fist = shoulder + (upper * UPPER_ARM + fore * FORE_ARM) * size
    blade = Vector(target) - fist
    length = blade.length - HILT * size
    direction = blade.normalized()
    past = over
    while past > 0 and (Vector(target) + direction * past).y < -0.2:
        past -= 0.05
    return pose(upper, fore, direction, length + max(past, 0.0), wide)


ARMS = [
    # name, side (+1 = its left), shoulder, size of the arm
    ("arm1", 1, (2.55, 8.85, 0.0), 1.0),
    ("arm2", -1, (-2.55, 8.85, 0.0), 1.0),
    ("arm3", 1, (2.35, 6.55, 0.35), 0.85),
    ("arm4", -1, (-2.35, 6.55, 0.35), 0.85),
]


def arm_clips(name, side, shoulder, size):
    """Clip name -> list of (share of the line, pose). The four cleavers wait at four different angles."""
    s = side
    shoulder = Vector(shoulder)
    poised = {
        "arm1": pose((s * 0.80, 0.35, 0.15), (s * 0.15, 0.75, 0.55), (s * 0.02, 0.50, 0.86), POISED_BLADE),
        "arm2": pose((s * 0.85, 0.05, 0.10), (s * 0.35, 0.60, 0.65), (-s * 0.12, 0.26, 0.96), POISED_BLADE),
        "arm3": pose((s * 0.85, -0.45, 0.15), (s * 0.20, -0.05, 1.0), (s * 0.05, 0.16, 0.99), POISED_BLADE * 0.92),
        "arm4": pose((s * 0.75, -0.65, 0.05), (s * 0.30, -0.35, 0.95), (-s * 0.06, -0.06, 1.0), POISED_BLADE * 0.92),
    }[name]
    # hit 1 straight down on the head, hit 2 slanting in from the right, hit 3 after a dip, hit 4 the biggest
    end = {
        "arm1": strike_end(shoulder, size, (0.0, 1.55, AHEAD), 1.0),
        "arm2": strike_end(shoulder, size, (0.25, 1.30, AHEAD), 1.3),
        "arm3": strike_end(shoulder, size, (-0.1, 1.45, AHEAD), 1.1),
        "arm4": strike_end(shoulder, size, (0.0, 0.85, AHEAD), 1.9, 1.45),
    }[name]
    up = pose((s * 0.55, 0.80, -0.20), (s * 0.12, 0.92, -0.35), (s * 0.02, 0.40, -0.92), POISED_BLADE * 1.05)
    far = pose((s * 0.55, 0.75, -0.40), (s * 0.12, 0.70, -0.70), (s * 0.02, 0.05, -1.0), POISED_BLADE * 1.1)
    over = pose((s * 0.50, 0.72, 0.45), (s * 0.08, 0.80, 0.60), (s * 0.02, 0.92, 0.38), end["length"] * 0.95)
    if name == "arm2":
        up = pose((s * 0.75, 0.62, -0.15), (s * 0.55, 0.80, -0.25), (s * 0.55, 0.65, -0.52), POISED_BLADE * 1.05)
        far = pose((s * 0.80, 0.55, -0.20), (s * 0.70, 0.65, -0.35), (s * 0.72, 0.42, -0.55), POISED_BLADE * 1.1)
        over = pose((s * 0.60, 0.65, 0.45), (s * 0.45, 0.70, 0.55), (s * 0.52, 0.75, 0.40), end["length"] * 0.95)
    if name == "arm4":
        up["wide"], far["wide"], over["wide"] = 1.2, 1.35, 1.45
        far["length"] *= 1.15
    lock = [(0.0, poised), (0.40, up), (0.66, far), (0.80, up), (0.90, over), (1.0, end)]
    if name == "arm3":
        dip = pose((s * 0.80, -0.55, 0.20), (s * 0.20, -0.55, 0.80), (s * 0.05, -0.30, 0.95), POISED_BLADE * 0.92)
        lock = [(0.0, poised), (0.22, dip), (0.48, up), (0.68, far), (0.82, up), (0.91, over), (1.0, end)]
    # after the blow: the blade stays in for a moment, then the arm draws back to where it waited
    back = pose((s * 0.55, 0.70, 0.45), (s * 0.15, 0.75, 0.65), (s * 0.04, 0.55, 0.83), POISED_BLADE)
    held = [(0.0, end), (0.30, end), (0.65, back), (1.0, poised)]
    drift = dict(poised)
    drift["upper"] = unit(poised["upper"] + Vector((0, 0.07, 0)))
    drift["fore"] = unit(poised["fore"] + Vector((0, 0.05, 0.02)))
    hover = [(0.0, poised), (0.5, drift), (1.0, poised)]
    # it grows out of the shoulder first, the cleaver after
    bud = pose((s * 0.9, -0.2, -0.35), (s * 0.3, 0.2, 0.3), (0, 0.6, 0.8), 0.05, 0.3, 0.02)
    open_hand = dict(poised)
    open_hand["length"], open_hand["wide"] = 0.05, 0.25
    appear = [(0.0, bud), (0.55, dict(open_hand, grow=1.06)), (0.68, open_hand), (0.92, dict(poised, length=poised["length"] * 1.08)), (1.0, poised)]
    gone = dict(poised, length=0.3, wide=0.2)
    fade = [(0.0, poised), (0.6, gone), (1.0, gone)]
    return {"appear": appear, "hover": hover, "lock": lock, "held": held, "fade": fade}


def turn_of(q):
    return [round(q.x, 6), round(q.y, 6), round(q.z, 6), round(q.w, 6)]


def arm_keys(clips, size):
    """Poses (directions) to what each node of the arm does: local turns and scales."""
    out = {}
    for clip, keys in clips.items():
        rows, last = [], {}
        for share, p in keys:
            shoulder = facing(p["upper"]).to_quaternion()
            elbow = facing(p["fore"]).to_quaternion()
            wrist = facing(p["blade"]).to_quaternion()
            turns = {"Shoulder": shoulder, "Shoulder/Elbow": shoulder.inverted() @ elbow, "Shoulder/Elbow/Wrist": elbow.inverted() @ wrist}
            for node, q in turns.items():    # the short way from the key before
                if node in last:
                    q.make_compatible(last[node])
                last[node] = q
            rows.append(dict(at=share, rotation={n: turn_of(q) for n, q in turns.items()},
                             scale={"Shoulder": [round(size * p["grow"], 4)] * 3,
                                    "Shoulder/Elbow/Wrist/Blade": [round(p["wide"], 4), round(p["wide"], 4), round(p["length"] / size, 4)]}))
        out[clip] = rows
    return out


# the body's own parts come one after another in its "appear" clip: (start share, end share)
BODY_PARTS = {"body_smoke": (0.0, 0.35), "body_core": (0.08, 0.45), "body_skirt": (0.15, 0.6), "body_torso": (0.38, 0.75),
              "body_mantle": (0.55, 0.85), "body_head": (0.62, 0.9), "body_mask": (0.75, 1.0)}
# where each grows from (so a part does not fly in from the floor)
BODY_PIVOT = {"body_smoke": (0, 0, 0), "body_core": (0, 3.0, -0.4), "body_skirt": (0, 5.0, -0.3), "body_torso": (0, 6.6, -0.2),
              "body_mantle": (0, 8.8, 0.0), "body_head": (0, 9.6, -0.1), "body_mask": (0, 10.5, 0.4)}


# ---------------------------------------------------------------- files

def export(parts):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for part in parts:
        obj = part.make()
        bpy.context.scene.collection.objects.link(obj)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=False, export_apply=False)


def write_rig():
    arms = []
    for name, side, shoulder, size in ARMS:
        arms.append(dict(name=name, shoulder=list(shoulder), size=size, clips=arm_keys(arm_clips(name, side, shoulder, size), size)))
    rig = dict(behind_hero=BEHIND_HERO, upper_arm=UPPER_ARM, fore_arm=FORE_ARM, arms=arms,
               body={n: dict(span=list(s), pivot=list(BODY_PIVOT[n])) for n, s in BODY_PARTS.items()})
    os.makedirs(os.path.dirname(RIG), exist_ok=True)
    with open(RIG, "w", encoding="utf-8") as f:
        json.dump(rig, f)


# ---------------------------------------------------------------- the pictures

def place(obj, position, rotation=None, scale=(1, 1, 1)):
    """Puts a part where the game would, numbers in game directions."""
    swap = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))).to_4x4()
    local = Matrix.LocRotScale(Vector(position), rotation or Matrix.Identity(3).to_quaternion(), Vector(scale))
    obj.matrix_world = swap @ local @ swap.inverted()


def assemble(meshes, states, origin):
    """One giant in the scene, `states` = a pose per arm."""
    scene = bpy.context.scene
    for name in BODY_PARTS:
        obj = bpy.data.objects.new(name, meshes[name])
        scene.collection.objects.link(obj)
        place(obj, origin)
    for (name, side, shoulder, size), p in zip(ARMS, states):
        at = Vector(origin) + Vector(shoulder)
        up, fore, blade = facing(p["upper"]), facing(p["fore"]), facing(p["blade"])
        elbow = at + unit(p["upper"]) * UPPER_ARM * size
        wrist = elbow + unit(p["fore"]) * FORE_ARM * size
        for part, spot, turn, scale in [("arm_upper", at, up, (size,) * 3), ("arm_fore", elbow, fore, (size,) * 3),
                                        ("arm_hand", wrist, blade, (size,) * 3), ("arm_grip", wrist, blade, (size,) * 3),
                                        ("arm_blade", wrist + unit(p["blade"]) * HILT * size, blade, (size * p["wide"], size * p["wide"], p["length"]))]:
            obj = bpy.data.objects.new(part, meshes[part])
            scene.collection.objects.link(obj)
            place(obj, spot, turn.to_quaternion(), scale)


def box(name, centre, half, colour):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    tree = mat.node_tree
    tree.nodes.clear()
    out, glow = tree.nodes.new("ShaderNodeOutputMaterial"), tree.nodes.new("ShaderNodeEmission")
    glow.inputs["Color"].default_value = (*colour, 1)
    tree.links.new(glow.outputs[0], out.inputs["Surface"])
    x, y, z = half
    corners = [(sx * x, sy * y, sz * z) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
    faces = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([bl(Vector(centre) + Vector(c)) for c in corners], [], faces)
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)


def hero_stand_in():
    """His real model for the size, else a plain red post."""
    if os.path.isfile(HERO_GLB):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=HERO_GLB)
        if set(bpy.data.objects) - before:
            return
    box("hero", (0, 0.9, 0), (0.3, 0.9, 0.2), (0.35, 0.02, 0.02))


def shoot(path, eye, look, fov_degrees, width=1600, height=1000):
    scene = bpy.context.scene
    camera = bpy.data.cameras.new("camera")
    camera.sensor_fit = "VERTICAL"
    camera.angle_y = math.radians(fov_degrees)
    obj = bpy.data.objects.new("camera", camera)
    scene.collection.objects.link(obj)
    obj.location = bl(eye)
    obj.rotation_euler = (bl(look) - bl(eye)).to_track_quat("-Z", "Y").to_euler()
    scene.camera = obj
    scene.render.resolution_x, scene.render.resolution_y = width, height
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def render(parts):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in engines else "BLENDER_EEVEE"
    scene.view_settings.view_transform = "Standard"
    if hasattr(scene.eevee, "taa_render_samples"):
        scene.eevee.taa_render_samples = 48
    world = bpy.data.worlds.new("sky")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.075, 0.085, 0.12, 1)
    meshes = {part.name: part.make().data for part in parts}
    os.makedirs(PICTURES, exist_ok=True)

    def stage(states):
        for obj in list(scene.collection.objects):
            bpy.data.objects.remove(obj)
        box("floor", (0, -0.1, 6), (14, 0.1, 18), (0.055, 0.045, 0.04))
        hero_stand_in()
        box("enemy", (0, 0.9, ENEMY_AT), (0.35, 0.9, 0.35), (0.25, 0.3, 0.4))
        assemble(meshes, states, (0, 0, -BEHIND_HERO))

    poised = [arm_clips(*arm)["hover"][0][1] for arm in ARMS]
    stage(poised)
    shoot(os.path.join(PICTURES, "warden_front.png"), (-7.0, 3.4, 22.0), (0.2, 7.4, -2.0), 47)
    ends = [arm_clips(*arm)["lock"][-1][1] for arm in ARMS]
    wound = arm_clips(*ARMS[3])["lock"][2][1]
    stage([ends[0], poised[1], poised[2], wound])
    shoot(os.path.join(PICTURES, "warden_side_first_hit.png"), (-34.0, 8.5, 4.0), (0, 6.6, 3.2), 38, 1600, 900)


def main():
    parts = [smoke(), core(), skirt(), torso(), mantle(), enlarged(head()), enlarged(mask()), *arm_parts()]
    export(parts)
    write_rig()
    print("WROTE", OUT, "parts", len(parts), "triangles", sum(len(f) - 2 for p in parts for f in p.faces))
    if "--render" in sys.argv:
        render(parts)
        print("WROTE pictures in", PICTURES)


main()
