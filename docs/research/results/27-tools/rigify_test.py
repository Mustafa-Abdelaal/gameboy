# Scratch test: Rigify human metarig -> generated rig -> crude skinned body -> glb with deform bones only.
import bpy, sys, os, time
out = sys.argv[sys.argv.index("--")+1]
bpy.ops.wm.read_factory_settings(use_empty=True)
import addon_utils
addon_utils.enable("rigify", default_set=True)
t0=time.time()
bpy.ops.object.armature_human_metarig_add()
meta = bpy.context.active_object
if "--seg1" in sys.argv:
    # one deform bone per limb part (no .001 twist segments): what a game rig wants
    n=0
    for pb in meta.pose.bones:
        if pb.rigify_type in ("limbs.super_limb","limbs.arm","limbs.leg","limbs.paw"):
            pb.rigify_parameters.segments = 1; n+=1
    print("limbs set to 1 segment:", n)
bpy.ops.pose.rigify_generate()
rig = bpy.data.objects.get("rig") or [o for o in bpy.data.objects if o.type=='ARMATURE' and o!=meta][0]
print("generate s", round(time.time()-t0,2), "bones total", len(rig.data.bones), "deform", sum(b.use_deform for b in rig.data.bones))
# crude body: one capsule-ish cylinder per main deform bone, weighted 100% to it (rigid segments, enough to see a pose)
import bmesh, mathutils
mesh = bpy.data.meshes.new("Body"); obj = bpy.data.objects.new("Body", mesh); bpy.context.collection.objects.link(obj)
bm = bmesh.new(); groups = {}
import re
main = [b for b in rig.data.bones if b.use_deform and re.match(r"DEF-(spine|shoulder|upper_arm|forearm|hand|thigh|shin|foot|toe)\b", b.name)]
dl = bm.verts.layers.deform.verify()
for i,b in enumerate(main):
    h = rig.matrix_world @ b.head_local; t = rig.matrix_world @ b.tail_local
    L = (t-h).length; r = 0.07 if "spine" in b.name else 0.045
    res = bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=r, radius2=r*0.8, depth=L)
    q = (t-h).normalized().to_track_quat('Z','Y')
    M = mathutils.Matrix.Translation((h+t)/2) @ q.to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=M, verts=res['verts'])
    vg = obj.vertex_groups.new(name=b.name)
    for v in res['verts']: v[dl][vg.index] = 1.0
bm.to_mesh(mesh); bm.free()
obj.parent = rig; mod = obj.modifiers.new("Armature","ARMATURE"); mod.object = rig
print("body verts", len(obj.data.vertices), "segments", len(main))
bpy.data.objects.remove(meta)
if "--fix" in sys.argv:
    # game-rig fix: give every deform bone a deform parent, following the ORG hierarchy
    bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True); bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode='EDIT'); eb=rig.data.edit_bones; fixed=[]
    for b in eb:
        if not b.name.startswith("DEF-"): continue
        p=b.parent
        while p and not p.name.startswith("DEF-"):
            p=p.parent
        if p: continue
        org=eb.get("ORG-"+b.name[4:])
        q=org.parent if org else None
        while q and not (q.name.startswith("ORG-") and eb.get("DEF-"+q.name[4:])):
            q=q.parent
        if q:
            b.use_connect=False; b.parent=eb["DEF-"+q.name[4:]]; fixed.append((b.name,b.parent.name))
    bpy.ops.object.mode_set(mode='OBJECT'); print("reparented", len(fixed), fixed[:8])
bpy.ops.object.select_all(action='DESELECT'); obj.select_set(True); rig.select_set(True)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_def_bones=True, export_animations=False, use_selection=True)
print("exported", out)
