# blender -b ... export.py -- <plan.json>
# Loads one Storm body plus its animation files, writes the list of every body clip, and (when the plan names clips)
# saves body + skeleton + those clips as one .glb, then re-opens the .glb and takes stills of each clip.
# plan: {"dir": folder with the .xfbin files, "model": "xxxxbod1.xfbin", "anims": [...], "list": "clips.tsv",
#        "out": "hero.glb" or "", "stills": "folder", "clips": {"new name": ["source clip", ...]},
#        "drop": [parts of mesh names to leave out], "pictures": {"material": "picture to use instead"}}   (both optional)
# More than one source clip under a name = those clips of the hero played one after another.
import bpy, sys, os, json, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
from mathutils import Vector

plan = json.load(open(sys.argv[sys.argv.index('--') + 1], encoding='utf-8'))
src = lambda n: os.path.join(plan['dir'], n)
imp, failed = common.load_addon()
bpy.ops.wm.read_homefile(use_empty=True)
sc = bpy.context.scene
sc.render.fps = 30
common.read(imp, failed, src(plan['model']), False)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
meshes = [o for o in common.body_meshes(arm) if not any(k in o.name for k in plan.get('drop', []))]
keep = set(meshes)
for o in meshes:
    print('BIND', o.name, o.parent_type, o.parent_bone or '-', [m.type for m in o.modifiers],
          [g.name for g in o.vertex_groups][:3], len(o.vertex_groups))
for name in plan['anims']:
    common.read(imp, failed, src(name), True)

def bone(suffix):
    return next(b.name for b in arm.pose.bones if b.name.endswith(suffix))

def pose(action, frame):
    ad = arm.animation_data_create()
    ad.action = action
    if action.slots: ad.action_slot = action.slots[0]
    sc.frame_set(int(frame))
    bpy.context.view_layer.update()

# every clip that moves this body
actions = {}
for a in bpy.data.actions:
    if a.get('xfbin_target') == arm.name and a.get('xfbin_driven_bones', 0) >= 30:
        actions[a.name.split(' (')[0]] = a
hips = bone(' pelvis')
with open(plan['list'], 'w', encoding='utf-8') as f:
    f.write('clip\tfile\tframes\tseconds\thip travel m\thip rise m\n')
    for n in sorted(actions):
        a = actions[n]
        first, last = a.frame_range
        pts = []
        for fr in range(int(first), int(last) + 1, 2):
            pose(a, fr)
            pts.append(arm.matrix_world @ arm.pose.bones[hips].head)
        travel = max((Vector((p.x, p.y)) - Vector((pts[0].x, pts[0].y))).length for p in pts)
        rise = max(p.z for p in pts) - min(p.z for p in pts)
        f.write('%s\t%s\t%d\t%.2f\t%.1f\t%.1f\n' % (n, os.path.basename(a.get('xfbin_source', '')),
                last - first, (last - first) / 30.0, travel, rise))
print('CLIPS', len(actions), 'FAILED', failed[:20])
if not plan.get('out'):
    sys.exit(0)

# plain materials: one picture each, which .glb can carry (the add-on's own shader can not be saved)
for o in meshes:
    for slot in o.material_slots:
        old = slot.material
        tex = next((n.image for n in old.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image), None)
        tex = bpy.data.images.get(plan.get('pictures', {}).get(old.name, ''), tex)
        new = bpy.data.materials.new(old.name + '_plain')
        new.use_nodes = True
        nt = new.node_tree
        bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
        bsdf.inputs['Roughness'].default_value = 1.0
        if tex:
            t = nt.nodes.new('ShaderNodeTexImage'); t.image = tex
            nt.links.new(t.outputs['Color'], bsdf.inputs['Base Color'])
        slot.material = new

arm.animation_data_create()
arm.animation_data.action = None
for t in list(arm.animation_data.nla_tracks):
    arm.animation_data.nla_tracks.remove(t)
def shape(action, frame):
    """Where every named joint is at this frame, to compare two poses."""
    pose(action, frame)
    return [pb.head.copy() for pb in arm.pose.bones]


def join_frame(a, b):
    """Storm cuts a combo into pieces: each starts in the pose where the one before struck. The frame of a closest to
    the start of b is where to change over; without this he would walk back to standing between two blows."""
    first, last = [int(f) for f in a.frame_range]
    goal = shape(b, b.frame_range[0])
    far = {f: sum((p - q).length for p, q in zip(shape(a, f), goal)) / len(goal) for f in range(first + 4, last + 1)}
    best = min(far, key=far.get)
    print('JOIN %s at frame %d of %d, %.3f m from %s' % (a.name, best, last, far[best], b.name))
    return best


for new, sources in plan['clips'].items():
    cuts = [join_frame(actions[s], actions[n]) for s, n in zip(sources, sources[1:])]
    arm.animation_data.action = None
    track = arm.animation_data.nla_tracks.new(); track.name = new
    start = 0
    for i, s in enumerate(sources):
        a = actions[s]
        strip = track.strips.new('%s_%d' % (new, i), start, a)
        if a.slots: strip.action_slot = a.slots[0]
        strip.extrapolation = 'NOTHING'
        if i < len(cuts): strip.action_frame_end = cuts[i]
        start = int(strip.frame_end)
    track.mute = True
# eyes and teeth hang from a bone through a helper object, which the export drops (they then stay where
# they were and float beside him): weld each to its bone instead
for pb in arm.pose.bones:
    pb.location = (0, 0, 0); pb.rotation_quaternion = (1, 0, 0, 0); pb.rotation_euler = (0, 0, 0); pb.scale = (1, 1, 1)
bpy.context.view_layer.update()
for o in meshes:
    holder = o
    while holder.parent and holder.parent_type != 'BONE': holder = holder.parent
    if holder.parent_type != 'BONE': continue
    name = holder.parent_bone
    place = arm.matrix_world.inverted() @ o.matrix_world
    o.data = o.data.copy()
    o.parent = arm; o.parent_type = 'OBJECT'
    o.matrix_parent_inverse.identity(); o.matrix_basis.identity()
    o.data.transform(place)
    o.vertex_groups.clear()
    o.vertex_groups.new(name=name).add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    print('WELDED', o.name, name)
for o in list(bpy.data.objects):
    if o != arm and o not in keep:
        bpy.data.objects.remove(o)
for o in bpy.data.objects: o.select_set(True); o.hide_set(False)
for pb in arm.pose.bones:
    pb.location = (0, 0, 0); pb.rotation_quaternion = (1, 0, 0, 0); pb.rotation_euler = (0, 0, 0); pb.scale = (1, 1, 1)
for t in arm.animation_data.nla_tracks: t.mute = False
bpy.ops.export_scene.gltf(filepath=plan['out'], export_format='GLB', use_selection=True,
    export_animation_mode='NLA_TRACKS', export_force_sampling=True, export_optimize_animation_size=False)
# cut the per-model prefix ('6kcm00t0 pelvis' -> 'pelvis') in the saved file, so every Storm hero shares
# tools/anim/bonemaps/storm.json. Done on the file: renaming inside Blender breaks the clips.
prefix = hips[:-len('pelvis')]
data = open(plan['out'], 'rb').read()
size = struct.unpack_from('<I', data, 12)[0]
gltf = json.loads(data[20:20 + size])
for node in gltf['nodes']:
    if node.get('name', '').startswith(prefix): node['name'] = node['name'][len(prefix):]
text = json.dumps(gltf, separators=(',', ':')).encode()
text += b' ' * (-len(text) % 4)
rest = data[20 + size:]
open(plan['out'], 'wb').write(struct.pack('<4sII', b'glTF', 2, 20 + len(text) + len(rest))
                              + struct.pack('<I4s', len(text), b'JSON') + text + rest)
print('SAVED', plan['out'], os.path.getsize(plan['out']))
if not plan['clips']: sys.exit(0)  # a body for a skin has no clips of its own, so there is nothing to take stills of

# stills from the saved file, so they show what the game will get
bpy.ops.wm.read_homefile(use_empty=True)
sc = bpy.context.scene
sc.render.fps = 30
bpy.ops.import_scene.gltf(filepath=plan['out'])
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
for t in arm.animation_data.nla_tracks: t.mute = True
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 4.5
d = Vector((0.8, -1.0, 0.15)).normalized()
cam.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
hips = 'pelvis'
floor = bpy.data.meshes.new('floor')
floor.from_pydata([(-3, -3, -0.01), (3, -3, -0.01), (3, 3, -0.01), (-3, 3, -0.01)], [], [(0, 1, 2, 3)])
sc.collection.objects.link(bpy.data.objects.new('floor', floor))
sc.render.engine = 'BLENDER_WORKBENCH'; sh = sc.display.shading
sh.light = 'FLAT'; sh.color_type = 'TEXTURE'; sh.background_type = 'VIEWPORT'; sh.background_color = (0.18, 0.2, 0.24)
sc.view_settings.view_transform = 'Standard'
sc.render.resolution_x = sc.render.resolution_y = plan.get('size', 400)
for new in plan['clips']:
    act = next(a for a in bpy.data.actions if a.name.split('_Armature')[0] == new or a.name == new)
    first, last = act.frame_range
    count = plan.get('count', 5)   # stills per clip
    for k in range(count):
        pose(act, first + (last - first) * k / (count - 1.0))
        p = arm.matrix_world @ arm.pose.bones[hips].head
        cam.location = Vector((p.x, p.y, 1.1)) + d * 20
        sc.render.filepath = os.path.join(plan['stills'], '%s_%d.png' % (new, k))
        bpy.ops.render.render(write_still=True)
print('ACTIONS', [(a.name, list(a.frame_range)) for a in bpy.data.actions])
