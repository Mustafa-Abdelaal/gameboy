"""Look at a 3D model and say whether it is ready for the Mixamo rigging route.

Run (from the repo root, relative paths):
    tools/blender/run_blender.sh tools/blender/inspect_model.py in.{glb,gltf,fbx,blend,vrm} report.json [--render-dir DIR]

Prints a short report and writes the same facts to report.json. With --render-dir it also
saves front.png and side.png (600x900, orthographic, Workbench) so you can look at it.
It never changes the model. Exit code 0 even for bad verdicts; 1 only if the file can't be read.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pipeline_common as pc

USAGE = "usage: inspect_model.py in.{glb,gltf,fbx,blend,vrm} report.json [--render-dir DIR]"
MAX_TRIANGLES = 150_000
CHIBI_HEAD_WIDTH = 0.25   # head width / body height above this looks chibi (head about 4 heads tall or less)
GODOT_BONES = {"Hips", "Spine", "Chest", "Neck", "Head", "LeftUpperArm", "RightUpperArm",
               "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot", "LeftHand"}

args = pc.script_args(USAGE)
render_dir = None
if "--render-dir" in args:
    k = args.index("--render-dir")
    if k + 1 >= len(args):
        sys.exit(USAGE)
    render_dir = args[k + 1]
    del args[k:k + 2]
if len(args) != 2:
    sys.exit(USAGE)
src, report_path = args

pc.import_model(src)
scene = bpy.context.scene
pieces = pc.mesh_pieces()
if not pieces:
    sys.exit("ERROR: no mesh found in " + src)

info, summ = pc.analyse_pieces(pieces)
full = pc.body_size(info, keep_far=True)
body = pc.body_size(info)
pose, span_ratio = pc.guess_pose(body)
far = [p for p in info if p["far_back"]]
side = [p for p in info if p["far_side"] and not p["far_back"]]
below = [p for p in info if p["below_feet"]]

# skeleton, animations, textures
armatures = [o for o in scene.objects if o.type == "ARMATURE"]
bones = [b.name for a in armatures for b in a.data.bones]
if not bones:
    names_kind = "none"
elif sum(n.startswith("mixamorig") for n in bones) > len(bones) / 2:
    names_kind = "mixamo"
elif len(GODOT_BONES & set(bones)) >= 8:
    names_kind = "godot-humanoid"
else:
    names_kind = "other"
anims = [{"name": a.name, "seconds": round((a.frame_range[1] - a.frame_range[0]) / scene.render.fps, 3)}
         for a in bpy.data.actions]
images = [i for i in bpy.data.images if i.type == "IMAGE" and (i.has_data or i.packed_file or i.filepath)]

# head width: x span of vertices in the top 12% of the body (a big head means chibi)
top_z = body["high"][2] - 0.12 * body["height"]
xs = []
for o, p in zip(pieces, info):
    if p["far_back"]:
        continue
    xs += [(o.matrix_world @ v.co).x for v in o.data.vertices if (o.matrix_world @ v.co).z > top_z]
head_ratio = (max(xs) - min(xs)) / body["height"] if xs else 0.0
triangles = pc.count_triangles(pieces)

# verdict
warn = []
if far:
    warn.append("%d piece(s) stick out far behind the body (hair, cloak, wings, tail): Mixamo may mistake them for arms" % len(far))
if below:
    warn.append("%d piece(s) float below the feet" % len(below))
if head_ratio > CHIBI_HEAD_WIDTH:
    warn.append("head is very wide for the body (%.2f of height): looks chibi, Mixamo may fail" % head_ratio)
if triangles > MAX_TRIANGLES:
    warn.append("%d triangles is a lot (limit %d): decimate first" % (triangles, MAX_TRIANGLES))
if not images:
    warn.append("no textures found")
if not bones and pose == "arms-down-or-other":
    warn.append("arms look down at the sides: Mixamo wants arms out (T or A pose)")
if bones and names_kind in ("mixamo", "godot-humanoid"):
    status, nxt = "already_rigged", "already has a skeleton with standard bone names: skip rigging, import into Godot (humanoid BoneMap)"
elif bones:
    status, nxt = "already_rigged", ("already has a skeleton, but with its OWN bone names: skip Mixamo, but a bone map is needed "
                                     "(pipeline/<id>/bonemap.json, proposed by the 'bonemap' step) so Godot can rename the bones to the humanoid names")
elif head_ratio > CHIBI_HEAD_WIDTH:
    status, nxt = "risky", "chibi-like proportions: try Mixamo anyway with body-only, expect bad limbs"
elif far:
    status, nxt = "needs_body_only", "run prep_for_mixamo.py with --body-only auto, rig the body at Mixamo, then attach_extras_to_rig.py"
else:
    status, nxt = "ok_for_mixamo", "run prep_for_mixamo.py, rig at Mixamo"

report = {
    "file": src, "pieces": len(pieces), "vertices": sum(p["verts"] for p in info), "triangles": triangles,
    "has_skeleton": bool(bones), "bone_count": len(bones), "bone_names_sample": bones[:8], "bone_naming": names_kind,
    "animations": anims,
    "height": round(full["height"], 4), "width": round(full["width"], 4), "depth": round(full["depth"], 4),
    "body_height": round(body["height"], 4), "body_width": round(body["width"], 4),
    "arm_span_ratio": round(span_ratio, 3), "pose_guess": pose,
    "facing": "-Y (front toward the camera in Blender)" if far else "unknown, assumed -Y",
    "head_width_ratio": round(head_ratio, 3),
    "back_plane_y": round(summ["back_plane"], 4), "far_back_limit_y": round(summ["far_limit"], 4),
    "far_pieces": far, "side_pieces": side, "below_feet_pieces": below,
    "textures": len(images),
    "verdict": {"status": status, "warnings": warn, "next_step": nxt},
}
with open(report_path, "w") as f:
    json.dump(report, f, indent=1)

# render
if render_dir:
    os.makedirs(render_dir, exist_ok=True)
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x, scene.render.resolution_y = 600, 900
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = full["height"] * 1.15
    scene.collection.objects.link(cam)
    scene.camera = cam
    centre = Vector(((full["low"][i] + full["high"][i]) / 2 for i in range(3)))
    for name, offset, rot in (("front", Vector((0, -20, 0)), (math.pi / 2, 0, 0)),
                              ("side", Vector((20, 0, 0)), (math.pi / 2, 0, math.pi / 2))):
        cam.location, cam.rotation_euler = centre + offset, rot
        scene.render.filepath = os.path.abspath(os.path.join(render_dir, name + ".png"))
        bpy.ops.render.render(write_still=True)

# one-screen summary
print("=" * 60)
print("MODEL", src)
print("pieces %d, vertices %d, triangles %d, textures %d" % (len(pieces), report["vertices"], triangles, len(images)))
print("size  h %.2f  w %.2f  d %.2f (own units)   pose guess: %s (arm span %.2f of height)" % (
    full["height"], full["width"], full["depth"], pose, span_ratio))
print("skeleton:", ("%d bones, names: %s" % (len(bones), names_kind)) if bones else "none",
      "| animations:", ", ".join("%s %.1fs" % (a["name"], a["seconds"]) for a in anims) or "none")
for label, lst in (("far behind", far), ("far to the side", side), ("below the feet", below)):
    if lst:
        print("%s: %s" % (label, ", ".join("#%d (%d verts)" % (p["index"], p["verts"]) for p in lst)))
print("VERDICT:", status)
for w in warn:
    print("  warning:", w)
print("  next:", nxt)
print("report written to", report_path)
