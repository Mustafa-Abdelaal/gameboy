# tools/storm/blender.sh ../../pipeline/jolyne/looks.py <out folder> <name=model.xfbin=colour.xfbin>...
# Front stills of several body + colour-file pairs in one Blender run, to pick the look.
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools', 'storm'))
import common

args = sys.argv[sys.argv.index('--') + 1:]
out, pairs = args[0], [a.split('=') for a in args[1:]]
imp, failed = common.load_addon()


def black(o, pixels):
    nodes = o.data.materials[0].node_tree.nodes
    img = next((n.image for n in nodes if n.type == 'TEX_IMAGE' and n.image), None)
    if not img or not o.data.uv_layers:
        return False
    if img.name not in pixels:
        pixels[img.name] = img.pixels[:]
    w, h = img.size
    total = 0.0
    for d in o.data.uv_layers.active.data:
        i = (int(d.uv.y % 1.0 * h) % h * w + int(d.uv.x % 1.0 * w) % w) * 4
        total += max(pixels[img.name][i:i + 3])
    return total < 0.02 * len(o.data.uv_layers.active.data)


for name, model, colour in pairs:
    bpy.ops.wm.read_homefile(use_empty=True)
    common.read(imp, failed, colour, False)
    common.read(imp, failed, model, False)
    arms = [o for o in bpy.data.objects if o.type == 'ARMATURE']
    for a in arms:
        print('ARM', name, a.name, len(common.body_meshes(a)))
    arm = max(arms, key=lambda a: len(common.body_meshes(a)))
    meshes = common.body_meshes(arm)
    print('MESHES', name, [(o.name, len(o.data.vertices), [m.name for m in o.data.materials if m]) for o in meshes])
    pixels = {}
    shown = [o for o in meshes if o.data.materials and not black(o, pixels) and '_eff' not in o.name]
    if not shown:
        print('EMPTY', name)
        continue
    for o in bpy.data.objects:
        if o.type == 'MESH':
            o.hide_render = o not in shown
    for m in bpy.data.materials:
        if m.node_tree:
            for n in m.node_tree.nodes:
                if n.type == 'TEX_IMAGE':
                    m.node_tree.nodes.active = n
    sc = bpy.context.scene
    pts = [o.matrix_world @ Vector(c) for o in shown for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    mid = (lo + hi) / 2
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = max(hi - lo) * 1.05
    sc.render.engine = 'BLENDER_WORKBENCH'
    sh = sc.display.shading
    sh.light = 'FLAT'
    sh.color_type = 'TEXTURE'
    sh.background_type = 'VIEWPORT'
    sh.background_color = (0.18, 0.2, 0.24)
    sc.view_settings.view_transform = 'Standard'
    sc.render.resolution_x, sc.render.resolution_y = 450, 700
    d = Vector((0.35, -1, 0)).normalized()
    cam.location = mid + d * 20 * max(hi - lo)
    cam.data.clip_end = 100 * max(hi - lo)
    cam.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(out, name + '.png')
    bpy.ops.render.render(write_still=True)
    print('DONE', name, [o.name for o in shown][:40])
print('FAILED', failed[:10])
