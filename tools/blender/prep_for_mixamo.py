"""Prepare a static humanoid model for Mixamo's auto-rigger.

Run with Blender (free, blender.org), no window needed, from the repo root:
    tools/blender/run_blender.sh tools/blender/prep_for_mixamo.py in.{glb,gltf,fbx,blend} out.fbx [--body-only [auto]]

--body-only (or --body-only auto) drops every piece that sticks out far behind the character
(long hair, cloaks, wings, floating tails), using the same rule as inspect_model.py. Mixamo's
auto-rigger fails on models like that: it mistakes the wings for arms. Rig the body-only file,
then bind the dropped pieces to the same skeleton with attach_extras_to_rig.py. If no piece is
far behind, nothing is dropped.

What it does: imports the model, joins the kept mesh pieces into one mesh, scales it to 1.8 m,
stands it on the floor at the origin, and exports an FBX with the textures embedded (Mixamo
accepts FBX or OBJ, not glb). It also writes out.prep.json (scale, shift, kept and dropped
piece numbers) which attach_extras_to_rig.py reads. If the arms look down at the sides it only
warns: Mixamo wants them out (T or A pose).
"""
import json
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pipeline_common as pc

USAGE = "usage: prep_for_mixamo.py in.{glb,gltf,fbx,blend} out.fbx [--body-only [auto]]"
args = pc.script_args(USAGE)
body_only = None  # None, "yes" or "auto"
if "--body-only" in args:
    k = args.index("--body-only")
    body_only = "yes"
    if k + 1 < len(args) and args[k + 1] == "auto":
        body_only = "auto"
        del args[k + 1]
    del args[k]
if len(args) != 2:
    sys.exit(USAGE)
src, dst = args

pc.import_model(src)
meshes = pc.mesh_pieces()
if not meshes:
    sys.exit("ERROR: no mesh found in " + src)
if any(o.type == "ARMATURE" for o in bpy.context.scene.objects):
    print("warning: the model already has a skeleton; it will be thrown away (inspect_model.py can tell you more)")

info, _ = pc.analyse_pieces(meshes)
pose, ratio = pc.guess_pose(pc.body_size(info))
if pose == "arms-down-or-other":
    print("warning: arms look down at the sides (arm span %.2f of height). Mixamo wants arms out (T or A pose). Exporting anyway." % ratio)

dropped = [p for p in info if body_only and p["far_back"]]
kept_info = [p for p in info if p not in dropped]
if body_only:
    print("body-only (%s): kept %d of %d pieces, dropped %d" % (body_only, len(kept_info), len(info), len(dropped)))
kept = [meshes[p["index"]] for p in kept_info]
for p in dropped:
    bpy.data.objects.remove(meshes[p["index"]], do_unlink=True)

bpy.ops.object.select_all(action="DESELECT")
for o in kept:
    o.select_set(True)
bpy.context.view_layer.objects.active = kept[0]
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.join()
obj = bpy.context.view_layer.objects.active

# remove leftover empties and skeletons (the file's wrapper nodes)
for o in list(bpy.context.scene.objects):
    if o is not obj:
        bpy.data.objects.remove(o, do_unlink=True)

bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
height = obj.dimensions.z
if height <= 0:
    sys.exit("ERROR: model has no height")
scale = pc.TARGET_HEIGHT / height
obj.scale *= scale
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
min_z = min(c.z for c in corners)
cx = sum(c.x for c in corners) / len(corners)
cy = sum(c.y for c in corners) / len(corners)
obj.location -= Vector((cx, cy, min_z))
bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)

# Mixamo's rigger fails ("error while generating motion") on files with big textures:
# shrink every image to at most MAX_TEXTURE_PX on its longer side before embedding.
MAX_TEXTURE_PX = 1024
for img in bpy.data.images:
    w, h = img.size
    if max(w, h) > MAX_TEXTURE_PX:
        k = MAX_TEXTURE_PX / max(w, h)
        img.scale(max(1, int(w * k)), max(1, int(h * k)))
        img.pack()

dst_abs = os.path.abspath(dst)
os.makedirs(os.path.dirname(dst_abs), exist_ok=True)
bpy.ops.export_scene.fbx(filepath=dst_abs, use_selection=True, path_mode="COPY",
                         embed_textures=True, apply_unit_scale=True)

sidecar = os.path.splitext(dst_abs)[0] + ".prep.json"
brief = lambda lst: [{"index": p["index"], "name": p["name"]} for p in lst]
with open(sidecar, "w") as f:
    json.dump({"source": src, "scale": scale, "shift": [cx, cy, min_z], "final_height": obj.dimensions.z,
               "body_only": body_only, "dropped_any": bool(dropped),
               "kept": brief(kept_info), "dropped": brief(dropped), "pose_guess": pose}, f, indent=1)
print("PREP: %s -> %s | scale %.4f | kept %d dropped %d | height %.3f | pose %s | sidecar %s" % (
    src, dst, scale, len(kept_info), len(dropped), obj.dimensions.z, pose, os.path.basename(sidecar)))
