# Runs inside Blender: one character in, one video + .blend + .json out.
import bpy, sys, os, re, json, importlib, traceback
from mathutils import Vector
addons, base, jid, outdir = sys.argv[sys.argv.index('--') + 1:][:4]
job = next(j for j in json.load(open(os.path.join(base, 'jobs.json'), encoding='utf-8'))['jobs'] if j['id'] == jid)
indir = os.path.join(base, 'jobs', jid)

sys.path.append(addons)
mod = importlib.import_module('Blender-XFBIN-Importer-main')
mod.register()
imp = importlib.import_module(mod.__name__ + '.blender.importer')
anim = importlib.import_module(mod.__name__ + '.blender.animation_import')
panel = importlib.import_module(mod.__name__ + '.blender.panels.anm_chunks_panel')
_add = anim.add_curve
def add_curve(action, path, index, *a, **k):
    if not anim.action_curves(action).find(path, index=index):   # skip the add-on's repeat crash
        _add(action, path, index, *a, **k)
anim.add_curve = add_curve
failed = []
def safe(fn):
    def run(*a, **k):
        try: return fn(*a, **k)
        except Exception as e:
            failed.append('%s: %s' % (getattr(a[0], 'name', '?'), e)); return []
    return run
panel.make_actions = safe(panel.make_actions)
if hasattr(panel, 'make_camera_actions'): panel.make_camera_actions = safe(panel.make_camera_actions)

class Op:
    def report(self, *a): pass

bpy.ops.wm.read_homefile(use_empty=True)
sc = bpy.context.scene
for name, anim_only in [(n, False) for n in job['full']] + [(n, True) for n in job['anim']]:
    settings = dict(use_full_material_names=False, import_textures=True, clear_textures=False,
                    skip_lod_tex=False, import_modelhit=False, animations_only=anim_only)
    try: imp.XfbinImporter(Op(), os.path.join(indir, name), settings).read(bpy.context)
    except Exception as e:
        failed.append('file %s: %s' % (name, e)); traceback.print_exc()
    if bpy.context.object and bpy.context.object.mode != 'OBJECT': bpy.ops.object.mode_set(mode='OBJECT')

def root_of(o):
    while o.parent: o = o.parent
    return o

kind = {'skl': 'jutsu', 'spl': 'ultimate', 'awa': 'awakening', 'aws': 'awakening'}
def label(a):
    f = os.path.basename(a.get('xfbin_source', ''))
    return ' '.join(x for x in (kind.get(f[4:7], ''), a.name.split(' (')[0]) if x)
def rank(a):
    n = a.name[4:]
    for i, k in enumerate(('cmb', 'cma', 'cmr', 'dsh', 'skl', 'spl')):
        if n.startswith(k): return i
    return 9

# the character skeletons: body and awakened forms, not effects
chars = []
for arm in [o for o in bpy.data.objects if o.type == 'ARMATURE']:
    clump = arm.name.split(' [C]')[0]
    if not re.match(r'^[0-9a-z]{4}(bod\d|awa|aws)$', clump) or 'cmn' in clump: continue
    acts = [a for a in bpy.data.actions if a.get('xfbin_target') == arm.name and a.get('xfbin_driven_bones', 0) >= 30]
    meshes = [o for o in bpy.data.objects if o.type == 'MESH' and root_of(o) == arm
              and not any(k in o.name for k in ('lod1', 'asianim', 'udeanm'))]
    if len(acts) >= 3 and meshes: chars.append((arm, acts, meshes))
if not chars:
    json.dump(dict(title=job['title'], clips=[], failed=failed[:20]), open(os.path.join(outdir, jid + '.json'), 'w', encoding='utf-8'))
    sys.exit(0)
chars.sort(key=lambda c: -len(c[1]))

for o in bpy.data.objects: o.hide_render = True; o.hide_set(True)
for m in bpy.data.materials:
    if m.node_tree:
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE': m.node_tree.nodes.active = n

cam_data = bpy.data.cameras.new('view'); cam_data.type = 'ORTHO'
cam = bpy.data.objects.new('view', cam_data); sc.collection.objects.link(cam); sc.camera = cam
direction = Vector((0.55, -1.0, 0.18)).normalized()
cam.rotation_euler = direction.to_track_quat('Z', 'Y').to_euler()

start = 1; clips = []
def key_vis(o, frame, visible):
    o.hide_viewport = o.hide_render = not visible
    o.keyframe_insert('hide_viewport', frame=frame); o.keyframe_insert('hide_render', frame=frame)
for arm, acts, meshes in chars:
    for o in meshes: o.hide_set(False)
    ad = arm.animation_data_create(); ad.action = None
    for t in list(ad.nla_tracks): ad.nla_tracks.remove(t)
    track = ad.nla_tracks.new()
    zs = [(o.matrix_world @ Vector(c)).z for o in meshes for c in o.bound_box]
    height = max(zs) - min(zs)
    bones = arm.pose.bones
    hip = next((b for b in bones if b.name.endswith(' pelvis')), None) or bones[0]
    first = start
    for a in sorted(acts, key=lambda a: (rank(a), a.name)):
        length = max(1, int(round(a.frame_range[1] - a.frame_range[0])))
        strip = track.strips.new(a.name[:60], start, a)
        if hasattr(strip, 'action_slot') and a.slots: strip.action_slot = a.slots[0]
        strip.extrapolation = 'NOTHING'
        sc.timeline_markers.new(label(a), frame=start)
        clips.append(dict(name=label(a), frame=start, length=length))
        start += length + 8
    size = max(3.6, min(height, 6) * 2.1)
    for f in range(first, start):
        sc.frame_set(f)
        p = arm.matrix_world @ hip.head
        cam.location = Vector((p.x, p.y, max(height * 0.5, p.z))) + direction * 20
        cam.keyframe_insert('location', frame=f)
        cam_data.ortho_scale = size; cam_data.keyframe_insert('ortho_scale', frame=f)
    if len(chars) > 1:
        for o in meshes:
            if first > 1: key_vis(o, 1, False)
            key_vis(o, first, True); key_vis(o, start, False)
sc.frame_start, sc.frame_end, sc.render.fps = 1, start - 1, 30
sc.frame_set(1)

sc.render.engine = 'BLENDER_WORKBENCH'
sh = sc.display.shading
sh.light = 'FLAT'; sh.color_type = 'TEXTURE'; sh.background_type = 'VIEWPORT'; sh.background_color = (0.18, 0.2, 0.24)
sc.view_settings.view_transform = 'Standard'
r = sc.render
r.resolution_x, r.resolution_y = 800, 600
r.use_stamp = True
for n in dir(r):
    if n.startswith('use_stamp_') and n != 'use_stamp_labels': setattr(r, n, False)
r.use_stamp_marker = True; r.stamp_font_size = 24
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == 'VIEW_3D':
            s = area.spaces.active
            s.shading.type = 'SOLID'; s.shading.light = 'FLAT'; s.shading.color_type = 'TEXTURE'
            s.overlay.show_overlays = False
            s.region_3d.view_perspective = 'CAMERA'

sc.frame_set(clips[0]['frame'] + clips[0]['length'] // 2)
r.image_settings.file_format = 'PNG'
r.filepath = os.path.join(outdir, jid + '.png'); bpy.ops.render.render(write_still=True)
sc.frame_set(1)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, jid + '.blend'), compress=True)
r.image_settings.media_type = 'VIDEO'; r.image_settings.file_format = 'FFMPEG'
r.ffmpeg.format = 'MPEG4'; r.ffmpeg.codec = 'H264'; r.ffmpeg.constant_rate_factor = 'MEDIUM'
r.filepath = os.path.join(outdir, jid + '.mp4'); r.use_file_extension = False
bpy.ops.render.render(animation=True)
json.dump(dict(title=job['title'], clips=clips, failed=failed[:20], forms=len(chars)),
          open(os.path.join(outdir, jid + '.json'), 'w', encoding='utf-8'), ensure_ascii=False)
