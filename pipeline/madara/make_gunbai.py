"""Builds Madara's war fan (gunbai): assets/weapons/madara_gunbai/madara_gunbai.glb, with its painted picture inside.

    tools/blender/run_blender.sh pipeline/madara/make_gunbai.py

His own model files have no fan, so it is modelled here. Metres. The origin is where the hand holds the handle, the
fan points along the glb's +Y, its two broad faces look along +Z and -Z. After a change: import, then look at the grip.
"""
import math
import os

import bmesh
import bpy
import numpy as np

OUT = os.path.abspath("assets/weapons/madara_gunbai/madara_gunbai.glb")
BUTT, NECK, TOP = -0.24, 0.17, 1.12  # the handle runs from BUTT to NECK, the face from NECK to TOP
THICK, RIM_WIDE = 0.014, 0.045  # half the thickness, and the width of the dark rim. Flat: a raised rim lets the black outline show on the face
PIC = 1024  # the picture covers x -0.5..0.5 and z 0.15..1.15
Z0 = 0.15


def half_width(t):
    """Half the width of the face at t (0 = neck, 1 = top): two lobes with a waist, rounded ends."""
    lower = 0.335 * math.sqrt(max(0.0, 1.0 - ((t - 0.27) / 0.27) ** 2)) if t < 0.54 else 0.0
    upper = 0.42 * math.sqrt(max(0.0, 1.0 - ((t - 0.70) / 0.30) ** 2)) if t > 0.40 else 0.0
    k = 40.0
    return math.log(math.exp(k * lower) + math.exp(k * upper)) / k - (math.log(2) / k if lower == upper else 0.0)


def outline():
    """The right-hand edge from the neck up to the top, as (x, z)."""
    pts = []
    for i in range(41):
        t = 0.5 - 0.5 * math.cos(math.pi * i / 40)
        x = 0.0 if i in (0, 40) else half_width(t)
        z = NECK + (TOP - NECK) * t
        z -= 0.035 * math.exp(-(x / 0.09) ** 2) * (1 if t > 0.5 else 0)  # the small dip at the top
        pts.append((x, z))
    return pts


def inset(pts, by):
    out = []
    for i, (x, z) in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
        dx, dz = b[0] - a[0], b[1] - a[1]
        n = math.hypot(dx, dz) or 1.0
        if i == 0:
            nx, nz = 0.0, 1.0
        elif i == len(pts) - 1:
            nx, nz = 0.0, -1.0
        else:
            nx, nz = -dz / n, dx / n
        out.append((max(0.0, x + nx * by), z + nz * by))
    return out


def uv_face(x, z):
    return (x + 0.5, z - Z0)


def paint():
    """The colour picture: pale face with grain, dark rim, six comma marks; strips for the rim (left) and the wrap (right)."""
    v, u = np.mgrid[0:PIC, 0:PIC] / PIC
    x, z = u - 0.5, v + Z0
    rgb = np.empty((PIC, PIC, 3))
    rgb[:] = (0.86, 0.79, 0.66)
    grain = np.sin(x * 95 + 2.0 * np.sin(z * 7)) > 0.93
    rgb[grain] = (0.79, 0.71, 0.57)
    rgb[np.abs(x) < 0.028] = (0.30, 0.10, 0.10)  # the stick, seen through the middle of the face
    ink = np.zeros((PIC, PIC), bool)
    for cx, cz, r, side in ((0.235, 0.845, 0.066, 1), (0.13, 0.99, 0.05, 1), (0.19, 0.43, 0.06, 1),
                            (-0.235, 0.845, 0.066, -1), (-0.13, 0.99, 0.05, -1), (-0.19, 0.43, 0.06, -1)):
        px, pz = (x - cx) * side, z - cz
        d = np.hypot(px, pz)
        ink |= (d < r)
        ang = np.arctan2(pz, px)  # the tail curls away under the round head and gets thinner
        a = np.mod(ang + math.pi / 2 + math.pi, 2 * math.pi) / (2 * math.pi)
        tx, tz = px + r * 0.9, pz
        td = np.hypot(tx, tz)
        sweep = np.mod(-np.arctan2(tz, tx), 2 * math.pi)
        width = r * 0.62 * np.clip(1.0 - sweep / 2.0, 0, 1)
        ink |= (np.abs(td - r * 1.25) < width) & (sweep < 2.0)
        ink &= ~((d < r * 0.30) & (d >= 0))
    rgb[ink] = (0.13, 0.08, 0.10)
    rgb[u < 0.07] = (0.16, 0.11, 0.14)  # rim
    wrap = u > 0.93
    band = np.mod(v * 16 + (u - 0.93) / 0.07 * 1.0, 1.0)
    rgb[wrap] = (0.45, 0.11, 0.11)
    rgb[wrap & (band < 0.16)] = (0.24, 0.06, 0.07)
    img = bpy.data.images.new("color", PIC, PIC, alpha=False)
    px = np.ones((PIC, PIC, 4), np.float32)
    px[..., :3] = rgb
    img.pixels.foreach_set(px.ravel())
    img.update()
    img.pack()
    return img


def build():
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")

    def face(cos, uvs, smooth=False):
        keep = [i for i in range(len(cos)) if (np.array(cos[i]) - np.array(cos[i - 1])).any()]
        if len(keep) < 3:
            return
        f = bm.faces.new([bm.verts.new(cos[i]) for i in keep])
        f.smooth = smooth
        for loop, i in zip(f.loops, keep):
            loop[uvl].uv = uvs[i]

    outer = outline()
    inner = inset(outer, RIM_WIDE)
    rim_uv = (0.03, 0.5)
    for sx in (1, -1):
        for sy in (1, -1):  # which broad side
            flip = sx * sy > 0

            def add(cos, uvs):
                face(cos[::-1] if flip else cos, uvs[::-1] if flip else uvs)
            for i in range(len(outer) - 1):
                (ax, az), (bx, bz) = outer[i], outer[i + 1]
                (cx, cz), (dx, dz) = inner[i], inner[i + 1]
                yr = -sy * THICK
                add([(sx * cx, yr, cz), (sx * ax, yr, az), (sx * bx, yr, bz), (sx * dx, yr, dz)], [rim_uv] * 4)
                add([(0, yr, cz), (sx * cx, yr, cz), (sx * dx, yr, dz), (0, yr, dz)],
                    [uv_face(0, cz), uv_face(sx * cx, cz), uv_face(sx * dx, dz), uv_face(0, dz)])
                add([(sx * ax, yr, az), (sx * ax, 0, az), (sx * bx, 0, bz), (sx * bx, yr, bz)], [rim_uv] * 4)

    def rod(rings, uv_of, sides=10):
        for (z0, r0), (z1, r1) in zip(rings, rings[1:]):
            for k in range(sides):
                a, b = 2 * math.pi * k / sides, 2 * math.pi * (k + 1) / sides
                cos = [(r * math.cos(t), r * math.sin(t) * 0.8, z) for r, t, z in
                       ((r0, a, z0), (r0, b, z0), (r1, b, z1), (r1, a, z1))]
                if r0 == 0:
                    cos, ks = cos[1:], (1, 2, 3)
                elif r1 == 0:
                    cos, ks = cos[:3], (0, 1, 2)
                else:
                    ks = (0, 1, 2, 3)
                uvs = [uv_of(k + (1 if j in (1, 2) else 0), z0 if j < 2 else z1, sides) for j in ks]
                face(cos, uvs, True)

    rod([(BUTT, 0.021), (NECK + 0.03, 0.021)], lambda k, z, n: (0.935 + 0.06 * k / n, (z - BUTT) / 0.5))
    dark = lambda k, z, n: rim_uv
    rod([(BUTT - 0.03, 0.0), (BUTT - 0.03, 0.026), (BUTT + 0.012, 0.030), (BUTT + 0.012, 0.0)], dark)  # end cap
    rod([(NECK - 0.03, 0.0), (NECK - 0.03, 0.030), (NECK + 0.05, 0.036), (NECK + 0.05, 0.0)], dark)  # collar
    rod([(NECK + 0.05, 0.024), (TOP - 0.06, 0.020), (TOP - 0.06, 0.0)], lambda k, z, n: (0.5, 0.4))  # stick up the face
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    mesh = bpy.data.meshes.new("Weapon")
    bm.to_mesh(mesh)
    bm.free()
    return mesh


bpy.ops.wm.read_factory_settings(use_empty=True)
mesh = build()
mat = bpy.data.materials.new("Gunbai")
mat.use_nodes = True
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Roughness"].default_value = 0.9
tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
tex.image = paint()
mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
mesh.materials.append(mat)
bpy.context.scene.collection.objects.link(bpy.data.objects.new("Weapon", mesh))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_animations=False)
print("GUNBAI faces %d, written %s" % (len(mesh.polygons), OUT))
