"""Makes assets/props/gintoki/{scooter,parfait,jump}.glb. Needs draw_textures.py first only for the game, not here.
Run: blender -b --factory-startup -P pipeline/gintoki/props/build_props.py -- <inbox/gintoki folder>
All points below are in glTF / Godot axes (x right, y up, z front). The source model faces -Z."""
import math
import sys

import bpy
from mathutils import Matrix, Vector

SRC = sys.argv[sys.argv.index("--") + 1]
OUT = "assets/props/gintoki"
PREFIX = "|model|arm:S_SKIN."


def to_blender(p):
    return Vector((p[0], -p[2], p[1]))


B = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))).to_4x4()  # Godot axes to Blender's


def in_godot_axes(m):
    return B @ m @ B.inverted()


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC + "/Gintoki Gintama.gltf")


def take(number):
    """The source mesh S_SKIN.<number> as a loose object at its rest place, without bones or materials."""
    obj = bpy.data.objects[PREFIX + number]
    world = obj.matrix_world.copy()
    obj.modifiers.clear()
    obj.parent = None
    obj.vertex_groups.clear()
    obj.data.materials.clear()
    obj.data.transform(world)
    obj.matrix_world = Matrix()
    return obj


def points(obj):
    return [Vector((v.co.x, v.co.z, -v.co.y)) for v in obj.data.vertices]


def middle(objs):
    ps = [p for o in objs for p in points(o)]
    return Vector([(min(p[i] for p in ps) + max(p[i] for p in ps)) / 2 for i in range(3)])


def move(obj, m):
    obj.data.transform(in_godot_axes(m))
    obj.data.update()


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    objs[0].name = name
    objs[0].data.name = name
    return objs[0]


def export(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath="%s/%s.glb" % (OUT, name), use_selection=True, export_materials="NONE",
                              export_animations=False, export_skins=False)
    ps = [p for o in objs for p in points(o)]
    print("SIZE", name, ["%.3f..%.3f" % (min(p[i] for p in ps), max(p[i] for p in ps)) for i in range(3)])


# Scooter: origin on the floor between the wheels, front to +Z. 017/019 are metal, the rest paint and lamps.
metal = [take(n) for n in ("017", "019")]
paint = [take(n) for n in ("018", "020", "021", "022")]
low = [p for o in metal + paint for p in points(o) if p.y < 0.03]
between = (min(p.z for p in low) + max(p.z for p in low)) / 2
floor = min(p.y for p in low)
scooter = [join(metal, "gintoki_scooter_metal"), join(paint, "gintoki_scooter_paint")]
for o in scooter:
    move(o, Matrix.Rotation(math.pi, 4, "Y") @ Matrix.Translation((0, -floor, -between)))
export(scooter, "scooter")

# Parfait: the glass lies along -Z in the source (the arm is stretched out). Stand it up; origin where the
# hand holds it, 4.5 cm above its foot.
glass = [take(n) for n in ("024", "025")]
axis = middle([glass[1]])
grip = Vector((axis.x, axis.y, 0.012))
up = Matrix.Rotation(math.pi / 2, 4, "X")  # -Z becomes +Y
glass = join(glass, "gintoki_parfait_glass")
move(glass, up @ Matrix.Translation(-grip))
# The spoon was in his other hand: stand it in the glass, scoop down, handle leaning out to one side.
spoon = [take(n) for n in ("026", "027")]
centre = middle(spoon)
spoon = join(spoon, "gintoki_parfait_spoon")
top = max(p.y for p in points(glass))
move(spoon, Matrix.Translation((0.028, top - 0.045, 0.0)) @ Matrix.Rotation(math.radians(-22), 4, "Z")
     @ Matrix.Rotation(-math.pi / 2, 4, "X") @ Matrix.Translation(-centre))
export([glass, spoon], "parfait")

# Jump: two halves hinged at the spine (the origin), closed; the cover looks +Z and the spine is at x = 0 with
# the pages towards -X. Turning the back half -180 degrees about Y opens it, pages towards -Z.
WIDE, TALL, HALF = 0.18, 0.26, 0.015
ATLAS = (2048.0, 512.0)


def half(name, z0, z1, outer, inner, spine_px):
    """One half of the magazine between z0 and z1. outer / inner: the atlas pixel column of the +Z and -Z page."""
    mesh = bpy.data.meshes.new(name)
    verts, faces, uvs = [], [], []

    def quad(corners, px0, px1):
        """corners: bottom left, bottom right, top right, top left, as seen from outside."""
        n = len(verts)
        verts.extend(to_blender(c) for c in corners)
        faces.append((n, n + 1, n + 2, n + 3))
        for px, v in ((px0, 0.0), (px1, 0.0), (px1, 1.0), (px0, 1.0)):
            uvs.append((px / ATLAS[0], v))

    x0, x1, y0, y1 = -WIDE, 0.0, -TALL / 2, TALL / 2
    quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], outer + 2, outer + 352)
    quad([(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)], inner + 2, inner + 352)
    quad([(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)], spine_px[0], spine_px[1])
    quad([(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], 1530, 1640)
    for y, a, b in ((y1, z1, z0), (y0, z0, z1)):
        # top and bottom: the sheets run along x, so the picture's lines are laid along it
        n = len(verts)
        verts.extend(to_blender(c) for c in ((x0, y, a), (x1, y, a), (x1, y, b), (x0, y, b)))
        faces.append((n, n + 1, n + 2, n + 3))
        for px, v in ((1650, 0.0), (1650, 1.0), (1760, 1.0), (1760, 0.0)):
            uvs.append((px / ATLAS[0], v))
    mesh.from_pydata(verts, [], faces)
    layer = mesh.uv_layers.new(name="UVMap")
    for i, uv in enumerate(uvs):
        layer.data[i].uv = uv
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


# +Z face of the front half is the cover; -Z face of the back half is the back cover.
front = half("gintoki_jump_front", 0.0, HALF, 0, 720, (1440, 1470))
back = half("gintoki_jump_back", -HALF, 0.0, 1080, 360, (1470, 1500))
export([front, back], "jump")
