"""Makes Kiana's greatsword (Flamescion, Honkai Impact 3rd) from the reference pictures; no free model of it exists.

Run from the repo root:
    tools/blender/run_blender.sh tools/blender/make_kiana_greatsword.py assets/weapons/kiana_greatsword.glb [preview.png]
Placing: the fist is at (0, 0, 0), the point is along Godot -Z (Blender +Y), the edges along X, the flat faces look along +-Y
of Godot (Blender Z). The hand rotation that fits this placing is in content/skins/kiana_default.tres (weapon_rotation_degrees).

In the flat drawing below s is the distance from the fist towards the point and a is the offset to the side that lies on
the left in sword_whole.jpg (the side the long pommel piece bulges to). Metres.
"""
import math
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
OUT, PREVIEW = args[0], (args[1] if len(args) > 1 else "")

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def material(name, colour, metallic=0.0, rough=0.4, glow=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    linear = [c ** 2.2 for c in colour] + [1.0]
    bsdf.inputs["Base Color"].default_value = linear
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    if glow > 0:
        bsdf.inputs["Emission Color"].default_value = linear
        bsdf.inputs["Emission Strength"].default_value = glow
    return m


BLACK = material("black", (0.09, 0.08, 0.10), 0.45, 0.35)
DARK = material("dark_red", (0.36, 0.04, 0.05), 0.3, 0.4, 0.1)
WHITE = material("white", (0.93, 0.92, 0.94), 0.25, 0.32, 0.08)
SILVER = material("silver", (0.62, 0.62, 0.70), 0.7, 0.3)
RED = material("red", (0.82, 0.11, 0.04), 0.15, 0.38, 0.35)
ORANGE = material("orange", (0.97, 0.36, 0.04), 0.1, 0.4, 0.55)
LIGHT = material("light_lines", (1.0, 0.68, 0.12), 0.0, 0.5, 2.2)
GEM_RED = material("gem_red", (1.0, 0.10, 0.08), 0.2, 0.15, 1.6)
GEM_BLUE = material("gem_blue", (0.20, 0.62, 1.0), 0.2, 0.15, 1.6)
GEM_YELLOW = material("gem_yellow", (1.0, 0.72, 0.10), 0.2, 0.15, 1.6)

made = []
wider = 1.0    # how much the pieces being made now are stretched across the blade


def mesh(name, verts, faces, materials, face_materials=None):
    verts = [(x * wider, y, z) for x, y, z in verts]
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    for m in materials:
        data.materials.append(m)
    if face_materials:
        for poly, index in zip(data.polygons, face_materials):
            poly.material_index = index
    data.update()
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)
    made.append(obj)
    return obj


def plate(name, outline, mat, thick, z=0.0, bevel=0.0025):
    """A flat piece with a bevelled rim: outline is [(s, a)], thick is its whole depth, centred on z."""
    n = len(outline)
    verts = [(a, s, z - thick / 2) for s, a in outline] + [(a, s, z + thick / 2) for s, a in outline]
    faces = [list(range(n))[::-1], list(range(n, 2 * n))]
    faces += [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]
    obj = mesh(name, verts, faces, [mat])
    if bevel > 0:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = min(bevel, thick * 0.4)
        mod.segments = 1
        mod.limit_method = "ANGLE"
    return obj


def both_faces(name, outline, mat, surface, thick=0.004, bevel=0.0012):
    """The same ornament on both flat faces."""
    for side in (-1, 1):
        plate(name, outline, mat, thick, side * (surface + thick / 2 - 0.0008), bevel)


def stripe(name, points, width, mat, surface, thick=0.0025):
    """A band of even width along a path, on both faces. Ends are cut to a slant."""
    left, right = [], []
    for i, (s, a) in enumerate(points):
        before = Vector(points[max(i - 1, 0)])
        after = Vector(points[min(i + 1, len(points) - 1)])
        here = Vector((s, a))
        one = (here - before).normalized() if i else (after - here).normalized()
        two = (after - here).normalized() if i < len(points) - 1 else one
        mid = (one + two).normalized()
        normal = Vector((-mid.y, mid.x))
        w = width / 2 / max(mid.dot(one), 0.5)
        left.append(tuple(here + normal * w))
        right.append(tuple(here - normal * w))
    for side in (-1, 1):
        z = side * (surface + thick / 2 - 0.0006)
        n = len(points)
        ring = left + right
        verts = [(a, s, z - thick / 2) for s, a in ring] + [(a, s, z + thick / 2) for s, a in ring]
        faces = []
        for i in range(n - 1):
            quad = [i, i + 1, n + i + 1, n + i]
            faces.append(quad[::-1])
            faces.append([q + 2 * n for q in quad])
            for x, y in ((i, i + 1), (n + i + 1, n + i)):
                faces.append([x, y, y + 2 * n, x + 2 * n])
        for x, y in ((0, n), (n - 1, 2 * n - 1)):
            faces.append([x, y, y + 2 * n, x + 2 * n])
        mesh(name, verts, faces, [mat])


# ---------------------------------------------------------------- the blade
# rows: s, a of the left edge, a of the right edge
BLADE = [(0.28, 0.078, -0.064), (0.42, 0.096, -0.072), (0.50, 0.088, -0.070), (0.62, 0.079, -0.066),
         (0.95, 0.072, -0.062), (1.16, 0.070, -0.064), (1.23, 0.084, -0.066), (1.33, 0.055, -0.056), (1.47, -0.012, -0.012)]
FACE, RIM = 0.011, 0.020    # half the thickness of the flat, width of the white edge bevel


def blade():
    rings = []
    for s, left, right in BLADE:
        rim = min(RIM, (left - right) / 2)
        t = FACE if left > right else 0.0
        rings.append([(left, s, 0), (left - rim, s, t), (right + rim, s, t), (right, s, 0), (right + rim, s, -t), (left - rim, s, -t)])
    verts = [v for ring in rings for v in ring]
    faces, which = [], []
    for r in range(len(rings) - 1):
        for k in range(6):
            faces.append([r * 6 + k, r * 6 + (k + 1) % 6, (r + 1) * 6 + (k + 1) % 6, (r + 1) * 6 + k])
            which.append(1 if k in (1, 4) else 0)
    faces.append(list(range(6)))
    which.append(1)
    mesh("blade", verts, faces, [WHITE, ORANGE], which)


wider = 1.22
blade()
# the red band down the middle
both_faces("core", [(0.34, 0.040), (0.80, 0.026), (1.14, 0.022), (1.36, -0.006), (1.14, -0.028), (0.80, -0.030), (0.34, -0.040)], RED, FACE, 0.002)
# the orange light lines: a long one down each side of the band, with the square steps of the lit blade
stripe("line_l", [(0.40, 0.058), (0.58, 0.052), (0.63, 0.038), (0.86, 0.036), (0.90, 0.047), (1.17, 0.047), (1.34, 0.022), (1.41, 0.000)],
       0.0075, LIGHT, FACE)
stripe("line_r", [(0.40, -0.047), (0.72, -0.042), (0.77, -0.030), (0.98, -0.030), (1.02, -0.043), (1.20, -0.042), (1.36, -0.022)],
       0.0075, LIGHT, FACE)
stripe("line_m", [(0.66, 0.006), (0.84, 0.004), (0.88, -0.009), (1.10, -0.009), (1.15, 0.001), (1.32, -0.004)], 0.0055, LIGHT, FACE + 0.002)
stripe("line_t", [(0.90, 0.020), (1.06, 0.019), (1.10, 0.028), (1.20, 0.028)], 0.0042, LIGHT, FACE + 0.002)
# black chevrons on the lower half of the blade, stacked, each pointing at the tip
for s, wide, long in ((0.46, 0.078, 0.20), (0.60, 0.056, 0.15), (0.73, 0.038, 0.11)):
    both_faces("chevron", [(s - 0.02, wide), (s + long * 0.45, wide * 0.30), (s + long, 0.0), (s + long * 0.45, -wide * 0.30),
                           (s - 0.02, -wide * 0.85), (s + 0.035, -wide * 0.25), (s + long * 0.35, 0.0), (s + 0.035, wide * 0.3)],
               BLACK, FACE + 0.002, 0.005)
# the white wing that runs from the guard down the left edge
plate("wing", [(0.02, 0.085), (0.16, 0.150), (0.30, 0.128), (0.52, 0.120), (0.80, 0.072), (0.46, 0.078), (0.22, 0.070)], WHITE, 0.018)
plate("wing_back", [(0.00, 0.098), (0.10, 0.178), (0.24, 0.160), (0.15, 0.146), (0.04, 0.100)], BLACK, 0.024)
# the short black fin on the right
plate("fin_r", [(0.14, -0.070), (0.26, -0.112), (0.50, -0.098), (0.40, -0.086), (0.56, -0.064), (0.30, -0.062)], BLACK, 0.022)

wider = 1.12
# ---------------------------------------------------------------- the guard with the three gems
plate("guard", [(0.085, 0.052), (0.130, 0.108), (0.235, 0.092), (0.300, 0.118), (0.330, 0.062), (0.470, 0.052), (0.400, 0.020),
                (0.520, 0.000), (0.385, -0.030), (0.440, -0.092), (0.300, -0.070), (0.215, -0.104), (0.120, -0.078), (0.085, -0.040)],
      BLACK, 0.052, bevel=0.007)
both_faces("guard_red", [(0.13, 0.084), (0.22, 0.070), (0.28, 0.092), (0.29, 0.058), (0.20, 0.046), (0.13, 0.060)], DARK, 0.026)
both_faces("guard_red2", [(0.33, -0.022), (0.41, -0.068), (0.37, -0.020), (0.47, 0.000), (0.37, 0.018), (0.41, 0.040), (0.31, 0.030)], RED, 0.026)
stripe("guard_trim", [(0.100, -0.036), (0.135, -0.062), (0.215, -0.082), (0.290, -0.052), (0.330, -0.060)], 0.008, SILVER, 0.026)


def gem(name, s, a, long, wide, mat, turn=0.0):
    c, n = math.cos(turn), math.sin(turn)
    outline = [(s + x * c - y * n, a + x * n + y * c) for x, y in ((-long / 2, 0), (-long / 5, wide / 2), (long / 4, wide / 2.4),
                                                                    (long / 2, 0), (long / 4, -wide / 2.4), (-long / 5, -wide / 2))]
    both_faces(name + "_seat", [(s + (x - s) * 1.35, a + (y - a) * 1.4) for x, y in outline], SILVER, 0.026, 0.004)
    both_faces(name, outline, mat, 0.029, 0.008, 0.003)


gem("gem_blue", 0.145, 0.004, 0.066, 0.022, GEM_BLUE, 0.12)
gem("gem_yellow", 0.222, 0.042, 0.070, 0.028, GEM_YELLOW, 0.55)
gem("gem_red", 0.292, -0.028, 0.098, 0.044, GEM_RED, -0.25)


# ---------------------------------------------------------------- the grip
def grip():
    sides = 10
    rows = [(-0.150, 0.020), (-0.135, 0.025), (-0.105, 0.019)]
    for k in range(7):    # wrapped bands
        s = -0.095 + k * 0.027
        rows += [(s, 0.0188), (s + 0.019, 0.0188), (s + 0.022, 0.0170), (s + 0.025, 0.0170)]
    rows += [(0.095, 0.022), (0.105, 0.028)]
    verts = [(r * 1.22 * math.cos(math.tau * k / sides), s, r * 0.85 * math.sin(math.tau * k / sides)) for s, r in rows for k in range(sides)]
    faces = [[i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k]
             for i in range(len(rows) - 1) for k in range(sides)]
    faces += [list(range(sides)), list(range((len(rows) - 1) * sides, len(rows) * sides))]
    mesh("grip", verts, faces, [BLACK])


wider = 1.0
grip()
# the bar that runs from the long piece down to the guard, past the knuckles
plate("bow", [(-0.190, 0.056), (-0.120, 0.082), (-0.010, 0.088), (0.100, 0.108), (0.135, 0.078), (0.000, 0.060), (-0.120, 0.048), (-0.160, 0.028)],
      BLACK, 0.026, bevel=0.005)
stripe("bow_white", [(-0.170, 0.062), (-0.110, 0.068), (-0.010, 0.074), (0.095, 0.092)], 0.008, WHITE, 0.013)
wider = 1.15

# ---------------------------------------------------------------- the long curved piece above the fist, ending in a white point
plate("pommel", [(-0.105, 0.040), (-0.170, 0.096), (-0.270, 0.122), (-0.390, 0.112), (-0.500, 0.068), (-0.560, 0.024),
                 (-0.445, 0.020), (-0.350, 0.038), (-0.255, 0.036), (-0.185, 0.008), (-0.130, -0.052), (-0.100, -0.030)],
      BLACK, 0.040, bevel=0.007)
plate("point", [(-0.470, 0.094), (-0.600, 0.078), (-0.740, -0.008), (-0.565, 0.008), (-0.505, 0.034)], WHITE, 0.022, bevel=0.005)
plate("point_back", [(-0.420, 0.030), (-0.520, 0.018), (-0.610, -0.022), (-0.470, -0.012), (-0.360, 0.014), (-0.385, 0.040)], SILVER, 0.016)
stripe("white_1", [(-0.140, 0.040), (-0.200, 0.078), (-0.285, 0.098), (-0.385, 0.090), (-0.480, 0.054)], 0.012, WHITE, 0.020)
stripe("white_2", [(-0.160, 0.030), (-0.215, 0.052), (-0.290, 0.068), (-0.380, 0.064), (-0.455, 0.040)], 0.008, WHITE, 0.020)
stripe("pommel_red", [(-0.190, 0.016), (-0.255, 0.043), (-0.350, 0.046), (-0.440, 0.030)], 0.007, RED, 0.020)
plate("spur", [(-0.230, 0.116), (-0.330, 0.156), (-0.420, 0.146), (-0.330, 0.134), (-0.300, 0.112)], BLACK, 0.018)
both_faces("collar", [(-0.135, -0.040), (-0.105, -0.075), (-0.060, -0.058), (-0.100, -0.020)], RED, 0.004, 0.006)

wider = 1.0

# ---------------------------------------------------------------- join and save
bpy.ops.object.select_all(action="DESELECT")
for obj in made:
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    for mod in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)
for obj in made:
    obj.select_set(True)
bpy.context.view_layer.objects.active = made[0]
bpy.ops.object.join()
sword = bpy.context.view_layer.objects.active
sword.name = sword.data.name = "KianaGreatsword"
sword.data.calc_loop_triangles()
span = [(min(v.co[i] for v in sword.data.vertices), max(v.co[i] for v in sword.data.vertices)) for i in range(3)]
print("GREATSWORD %d triangles, width %.3f, point %.3f, top %.3f, depth %.3f" % (
    len(sword.data.loop_triangles), span[0][1] - span[0][0], span[1][1], span[1][0], span[2][1] - span[2][0]))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True)

if PREVIEW:    # point down, like sword_whole.jpg
    camera = bpy.data.cameras.new("cam")
    camera.type = "ORTHO"
    camera.ortho_scale = 2.3
    cam = bpy.data.objects.new("cam", camera)
    scene.collection.objects.link(cam)
    cam.location = (0.0, (span[1][0] + span[1][1]) / 2, 4.0)
    cam.rotation_euler = (0.0, 0.0, math.pi)
    scene.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 2.0
    sun.rotation_euler = (math.radians(35), math.radians(25), 0)
    scene.collection.objects.link(sun)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.22, 0.17, 0.30, 1)
    scene.world = world
    scene.view_settings.view_transform = "Standard"
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.render.resolution_x, scene.render.resolution_y = 500, 1800
    camera.sensor_fit = "VERTICAL"
    scene.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
