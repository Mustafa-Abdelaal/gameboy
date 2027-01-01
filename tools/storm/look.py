# blender -b --factory-startup --python look.py -- <out.png> <model.xfbin>
# A front and a side still of one model, to see which outfit it is. Also prints its meshes and bones.
import bpy, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
from mathutils import Vector
out, model = sys.argv[sys.argv.index('--') + 1:][:2]
imp, failed = common.load_addon()
bpy.ops.wm.read_homefile(use_empty=True)
common.read(imp, failed, model, False)
sc = bpy.context.scene
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
meshes = common.body_meshes(arm)
print('ARM', arm.name, len(arm.data.bones), arm.scale[:])
for b in arm.data.bones: print('BONE', b.name, '<', b.parent.name if b.parent else '-', '@', *['%.4f' % c for c in b.head_local])
for o in bpy.data.objects:
    if o.type == 'MESH':
        print('MESH', o.name, len(o.data.vertices), o in meshes, [m.name for m in o.data.materials if m])
        o.hide_render = o not in meshes
for m in bpy.data.materials:
    if m.node_tree:
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE':
                m.node_tree.nodes.active = n
                print('TEX', m.name, n.image.name if n.image else None)
pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
print('BOX', lo[:], hi[:])
mid = (lo + hi) / 2
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(hi - lo) * 1.1
sc.render.engine = 'BLENDER_WORKBENCH'; sh = sc.display.shading
sh.light = 'FLAT'; sh.color_type = 'TEXTURE'; sh.background_type = 'VIEWPORT'; sh.background_color = (0.18, 0.2, 0.24)
sc.view_settings.view_transform = 'Standard'
sc.render.resolution_x = sc.render.resolution_y = 700
for name, d in (('front', (0, -1, 0)), ('side', (1, -0.3, 0))):
    d = Vector(d).normalized()
    cam.location = mid + d * 20 * max(hi - lo)
    cam.data.clip_end = 100 * max(hi - lo)
    cam.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    sc.render.filepath = out.replace('.png', '_%s.png' % name); bpy.ops.render.render(write_still=True)
for img in bpy.data.images:
    if img.size[0]:
        print('IMG', img.name, img.size[:])
        img.save_render(out.replace('.png', '_tex_%s.png' % img.name.replace('/', '_')))
print('FAILED', failed[:10])
