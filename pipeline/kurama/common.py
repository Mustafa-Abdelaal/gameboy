"""Shared by Kurama's Blender scripts: loading the source model, and pictures with a measuring grid.
Positions are metres: x = his left, y = behind him, z = up, the lowest foot at 0."""
import math
import os

import bpy
import numpy as np
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SOURCE = os.path.join(ROOT, "pipeline/kurama/work/kurama_godot.glb")  # copy of inbox/kurama/kurama_godot.glb
FULL_HEIGHT = 2.9  # metres, lowest claw to the top of the raised balls; puts the tops of the heads near 2.6


def load():
    """The source model as one object at its true size, seams welded."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SOURCE)
    o = [x for x in bpy.data.objects if x.type == "MESH"][0]
    bpy.context.view_layer.update()
    w = o.matrix_world.copy()
    o.parent = None
    o.data.transform(w)
    o.matrix_world.identity()
    for x in list(bpy.data.objects):
        if x != o:
            bpy.data.objects.remove(x)
    flat_uvs(o)
    v = points(o)
    lo, hi = v.min(0), v.max(0)
    s = FULL_HEIGHT / (hi[2] - lo[2])
    v = (v - [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]]) * s + [0, BODY_Y, 0]
    o.data.vertices.foreach_set("co", v.astype(np.float32).ravel())
    o.data.update()
    return o


BODY_Y = 0.45  # metres the middle of the trunk stands in front of the middle of the box round the whole model


def flat_uvs(o):
    """The file stores its picture places shrunk and stretches them in the material. Bake that into the places themselves."""
    nodes = o.data.materials[0].node_tree.nodes
    maps = [n for n in nodes if n.type == "MAPPING"]
    if not maps:
        return
    sx, sy = maps[0].inputs["Scale"].default_value[:2]
    ox, oy = maps[0].inputs["Location"].default_value[:2]
    layer = o.data.uv_layers.active.data
    uv = np.empty(len(layer) * 2, np.float32)
    layer.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2) * [sx, sy] + [ox, oy]  # the mapping node works on Blender's own (flipped) places
    layer.foreach_set("uv", uv.astype(np.float32).ravel())
    links = o.data.materials[0].node_tree.links
    for n in maps:
        for l in list(n.outputs[0].links):
            links.remove(l)
        nodes.remove(n)
    for n in [n for n in nodes if n.type == "UVMAP"]:
        nodes.remove(n)


def base_image(o):
    bsdf = next(n for n in o.data.materials[0].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    n = bsdf.inputs["Base Color"].links[0].from_node
    while n.type != "TEX_IMAGE":
        n = n.inputs[0 if n.type != "MIX" else 6].links[0].from_node
    o.data.materials[0].node_tree.nodes.active = n
    return n.image


def points(o):
    v = np.empty(len(o.data.vertices) * 3, np.float32)
    o.data.vertices.foreach_get("co", v)
    return v.reshape(-1, 3).astype(float)


class Camera:
    """Straight-on (no perspective) pictures. degrees: 0 = front, 90 = from his left, 180 = back."""

    def __init__(self, size=(1000, 1000), light="STUDIO"):
        sc = bpy.context.scene
        sc.render.engine = "BLENDER_WORKBENCH"
        sc.display.shading.light = light
        sc.display.shading.color_type = "TEXTURE"
        sc.render.film_transparent = True
        sc.view_settings.view_transform = "Standard"
        sc.render.resolution_x, sc.render.resolution_y = size
        self.size = size
        self.cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        self.cam.data.type = "ORTHO"
        sc.collection.objects.link(self.cam)
        sc.camera = self.cam
        self.tmp = os.path.join(bpy.app.tempdir, "shot.png")

    def shot(self, middle, scale, degrees, tilt=0, grid=0.0):
        a, b = math.radians(degrees), math.radians(tilt)
        off = Vector((math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b)))
        self.cam.location = Vector(middle) + off * 20
        self.cam.rotation_euler = (math.pi / 2 - b, 0, a)
        self.cam.data.ortho_scale = scale
        bpy.context.scene.render.filepath = self.tmp
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(self.tmp, check_existing=False)
        W, H = self.size
        px = np.array(im.pixels[:]).reshape(H, W, 4)[::-1]
        bpy.data.images.remove(im)
        px = px[:, :, :3] * px[:, :, 3:] + 0.6 * (1 - px[:, :, 3:])
        if grid:  # lines every `grid` metres of the picture's own right/up axes; red = 0, black = whole metres
            right = Vector((math.cos(a), math.sin(a), 0))
            cu, cv = right.dot(Vector(middle)), middle[2]
            ppm = max(W, H) / scale
            for axis, c, n in ((1, cu, W), (0, cv, H)):
                for k in range(-40, 41):
                    value = k * grid
                    p = int((value - c) * ppm + n / 2) if axis == 1 else int(n / 2 - (value - c) * ppm)
                    if 0 <= p < n:
                        col = [1, 0, 0] if k == 0 else ([0, 0, 0] if abs(value - round(value)) < 1e-6 else [0.35, 0.35, 0.8])
                        line = px[:, p] if axis == 1 else px[p]
                        line[:] = line * 0.6 + np.array(col) * 0.4
        return np.concatenate([px, np.ones((H, W, 1))], 2)


def save_sheet(rows, path):
    a = np.concatenate([np.concatenate(r, 1) for r in rows], 0)
    im = bpy.data.images.new("sheet", a.shape[1], a.shape[0], alpha=True)
    im.pixels = a[::-1].astype(np.float32).ravel()
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)
    print("SHEET " + path)
