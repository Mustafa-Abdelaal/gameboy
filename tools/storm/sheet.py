# blender -b --factory-startup --python sheet.py -- <plan.json> <folder> [max hip travel m] [name pattern]
# For choosing clips: 8 stills of every clip that stays in place and is long enough to be a move, side by side, straight
# from the .xfbin files (nothing is exported). Then tools/storm/sheet_join.py <folder> <out.png>
# joins them (needs a Python with Pillow: ~/.cache/compare-venv/bin/python -I), one row per clip with its name and length. Same plan file as export.py; the camera follows the hips.
import bpy, sys, os, json, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:]
plan, out = json.load(open(args[0], encoding='utf-8')), args[1]
limit = float(args[2]) if len(args) > 2 else 3.0
wanted = re.compile(args[3] if len(args) > 3 else r'cmb|cma|skl|spl|atk|ata|win|nut|gh[tf]')
SHOTS, SHORTEST = 8, 10
os.makedirs(out, exist_ok=True)
imp, failed = common.load_addon()
bpy.ops.wm.read_homefile(use_empty=True)
sc = bpy.context.scene
sc.render.fps = 30
common.read(imp, failed, os.path.join(plan['dir'], plan['model']), False)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
meshes = common.body_meshes(arm)
for name in plan['anims']:
    common.read(imp, failed, os.path.join(plan['dir'], name), True)
for o in bpy.data.objects:
    if o.type == 'MESH': o.hide_render = o not in meshes
for m in bpy.data.materials:
    if m.node_tree:
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE': m.node_tree.nodes.active = n
hips = next(b.name for b in arm.pose.bones if b.name.endswith(' pelvis'))
floor = bpy.data.meshes.new('floor')
floor.from_pydata([(-30, -30, -0.01), (30, -30, -0.01), (30, 30, -0.01), (-30, 30, -0.01)], [], [(0, 1, 2, 3)])
sc.collection.objects.link(bpy.data.objects.new('floor', floor))
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 3.4
d = Vector((0.9, -1.0, 0.2)).normalized()
cam.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
sc.render.engine = 'BLENDER_WORKBENCH'; sh = sc.display.shading
sh.light = 'FLAT'; sh.color_type = 'TEXTURE'; sh.background_type = 'VIEWPORT'; sh.background_color = (0.18, 0.2, 0.24)
sc.view_settings.view_transform = 'Standard'
sc.render.resolution_x = sc.render.resolution_y = 180

def pose(a, frame):
    ad = arm.animation_data_create(); ad.action = a
    if a.slots: ad.action_slot = a.slots[0]
    sc.frame_set(int(frame)); bpy.context.view_layer.update()
    return arm.matrix_world @ arm.pose.bones[hips].head

rows = []
for a in sorted(bpy.data.actions, key=lambda a: a.name):
    name = a.name.split(' (')[0]
    if a.get('xfbin_target') != arm.name or a.get('xfbin_driven_bones', 0) < 30 or not wanted.search(name): continue
    first, last = a.frame_range
    if last - first < SHORTEST: continue
    pts = [pose(a, f) for f in range(int(first), int(last) + 1, 3)]
    travel = max((Vector((p.x, p.y)) - Vector((pts[0].x, pts[0].y))).length for p in pts)
    if travel > limit: continue
    for k in range(SHOTS):
        p = pose(a, first + (last - first) * k / (SHOTS - 1))
        cam.location = Vector((p.x, p.y, max(1.0, p.z))) + d * 40
        sc.render.filepath = os.path.join(out, '%s-%d.png' % (name, k))
        bpy.ops.render.render(write_still=True)
    rows.append('%s\t%.2f s\t%.1f m' % (name, (last - first) / 30.0, travel))
open(os.path.join(out, 'rows.tsv'), 'w', encoding='utf-8').write('\n'.join(rows))
print('ROWS', len(rows), 'FAILED', failed[:10])
