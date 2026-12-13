"""Put the pieces that prep_for_mixamo.py --body-only dropped (hair, cloak, wings...)
back onto the skeleton Mixamo built, and export one rigged .glb for Godot.

Run with Blender, no window needed, from the repo root:
    tools/blender/run_blender.sh tools/blender/attach_extras_to_rig.py original.glb rigged.fbx out.glb \
        [--prep X.prep.json] [--overrides O.json] [--floating hips|drop] [--report R.json]

original.glb  the full model you gave prep_for_mixamo.py (.glb/.gltf/.fbx)
rigged.fbx    what Mixamo returned ("With Skin"); has the Mixamo skeleton and the body
out.glb       the result: skeleton, body and all the dropped pieces
--prep        the sidecar prep_for_mixamo.py wrote. Gives the scale, shift and which pieces were
              dropped. Default: looked for next to rigged.fbx (name without a trailing " (2)"),
              else everything is recomputed from the original with the inspect_model.py rule.
--overrides   JSON like {"5": "Head", "wing": "mixamorig:Spine2", "3": "drop", "jacket": "skin"}: piece
              number or a part of its name -> bone (short names get "mixamorig:" in front), "drop",
              "skin" (force skinned mode) or "rigid" (force the one-trunk-bone mode).
--floating    what to do with a piece floating far from the body: bind to the hips (default) or drop.
--report      JSON listing each piece, its bone, its distance, and the totals (default: out.report.json).

How a dropped piece is attached: it is moved and scaled the same way the prep script moved the
body. Then one of two modes is chosen per piece (the report says which):
  rigid    the body vertex nearest to the piece is found and the whole piece is bound to the bone
           that mostly moves it (hair near the head follows the head, wings near the back follow
           the spine). Only the trunk is searched (hips, spine, neck, head), so a cloak never gets
           bound to a leg. The piece follows ONE bone rigidly (no bending, no physics).
  skinned  for big outfit parts (jacket with sleeves, shoulder pads, back plates): every vertex
           copies all bone weights of its nearest body vertex (any bone), so sleeves follow the
           arms. Chosen automatically when the piece is not floating, has no override, and at least
           5% of its vertices have a nearest body vertex dominated by a non-trunk bone (shoulder,
           arm, hand, leg...). Otherwise rigid.
After binding, it checks the result and exits with an error if something is wrong.
"""
import json
import os
import re
import sys

import bpy
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pipeline_common as pc

USAGE = ("usage: attach_extras_to_rig.py original.glb rigged.fbx out.glb "
         "[--prep X.prep.json] [--overrides O.json] [--floating hips|drop] [--report R.json]")
FLOATING_DIST = 0.08   # metres; a piece whose closest point is further than this is "floating"
FLOATING_BONE = "mixamorig:Hips"
TRUNK = {"Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"}
EXPECTED_BONES = 65
SKIN_MIN_SHARE = 0.05  # share of a piece's vertices nearest to a non-trunk bone (arm, hand, leg) that makes it "skinned"


def take_option(args, name, default=None):
    if name in args:
        k = args.index(name)
        if k + 1 >= len(args):
            sys.exit(USAGE)
        value = args[k + 1]
        del args[k:k + 2]
        return value
    return default


args = pc.script_args(USAGE)
prep_path = take_option(args, "--prep")
overrides_path = take_option(args, "--overrides")
floating_policy = take_option(args, "--floating", "hips")
report_path = take_option(args, "--report")
if len(args) != 3 or floating_policy not in ("hips", "drop"):
    sys.exit(USAGE)
glb, rig_fbx, dst = args
report_path = report_path or os.path.splitext(dst)[0] + ".report.json"
for path in (glb, rig_fbx):
    if not os.path.isfile(path):
        sys.exit("ERROR: file not found: " + path)

# find the prep sidecar
if not prep_path:
    stem = os.path.splitext(rig_fbx)[0]
    for cand in (re.sub(r" \(\d+\)$", "", stem) + ".prep.json", stem + ".prep.json"):
        if os.path.isfile(cand):
            prep_path = cand
            break
prep = json.load(open(prep_path)) if prep_path else None
overrides = json.load(open(overrides_path)) if overrides_path else {}

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# 1. the rigged body from Mixamo
bpy.ops.import_scene.fbx(filepath=rig_fbx)
arms = [o for o in scene.objects if o.type == "ARMATURE"]
bodies = [o for o in scene.objects if o.type == "MESH"]
if not arms or not bodies:
    sys.exit("ERROR: %s has no armature and mesh; use the Mixamo FBX 'With Skin'" % rig_fbx)
arm, body = arms[0], bodies[0]
# Some rigging services (Meshy) return the Mixamo skeleton at another size (1.9 m instead of 1.8 m):
# scale the whole rigged body to the standard height so the dropped pieces line up with it.
bpy.context.view_layer.update()
_lo, _hi = pc.bbox(body)
if _hi.z - _lo.z > 0 and abs((_hi.z - _lo.z) - pc.TARGET_HEIGHT) > 0.02:
    _k = pc.TARGET_HEIGHT / (_hi.z - _lo.z)
    print("rigged body is %.3f m tall: scaling the rig by %.4f to %.1f m" % (_hi.z - _lo.z, _k, pc.TARGET_HEIGHT))
    body.data.transform(Matrix.Scale(_k, 4))           # the body's vertices
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")               # and every bone, about the origin
    # Read every bone first, then write: moving a parent's tail also moves the head of a child joined to
    # it, so scaling bone by bone in place scales some joints twice (wrong pivots: long fingers, torn arms).
    _ends = [(_eb, _eb.head * _k, _eb.tail * _k, _eb.roll) for _eb in arm.data.edit_bones]
    for _eb, _head, _tail, _roll in _ends:
        _eb.head, _eb.tail, _eb.roll = _head, _tail, _roll
    _off = max(max((_eb.head - _head).length, (_eb.tail - _tail).length) for _eb, _head, _tail, _roll in _ends)
    if _off > 1e-4:
        sys.exit("ERROR: rescaling the rig moved a bone %.4f m away from where it belongs" % _off)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()
arm.name = "Armature"      # the Godot import expects the skeleton under a node called Armature
arm.data.name = "Armature"
rig_objects = set(scene.objects)

# 2. the original model
if os.path.splitext(glb)[1].lower() == ".fbx":
    bpy.ops.import_scene.fbx(filepath=glb)
else:
    bpy.ops.import_scene.gltf(filepath=glb)
bpy.context.view_layer.update()
pieces = [o for o in pc.mesh_pieces() if o not in rig_objects]
info, _ = pc.analyse_pieces(pieces)

if prep:
    done = {p["index"] for p in prep["kept"]} | {p["index"] for p in prep["dropped"]}
    if done != set(range(len(pieces))):
        sys.exit("ERROR: %s does not match %s (%d pieces, sidecar knows %d)" % (prep_path, glb, len(pieces), len(done)))
    extra_ids = [p["index"] for p in prep["dropped"]]
    scale, shift = prep["scale"], Vector(prep["shift"])
    print("using", prep_path)
else:
    extra_ids = [p["index"] for p in info if p["far_back"]]
    kept_size = pc.body_size(info)
    scale = pc.TARGET_HEIGHT / kept_size["height"]
    shift = Vector(((kept_size["low"][0] + kept_size["high"][0]) / 2 * scale,
                    (kept_size["low"][1] + kept_size["high"][1]) / 2 * scale, kept_size["low"][2] * scale))
    print("no prep sidecar found, recomputed scale and shift")
print("scale", scale, "shift", tuple(shift))
move = Matrix.Translation(-shift) @ Matrix.Scale(scale, 4)
extras = [pieces[i] for i in extra_ids]
kept_objs = [o for i, o in enumerate(pieces) if i not in extra_ids]
# Game rips ship lower-detail copies of the whole body ("[l1]", "[l2]", "[l3]" prefixes). Left in, they
# show through the real body (wrong size, washed-out colors). Keep only the full-detail pieces.
_lods = [o for o in pieces if re.match(r"^\[l[1-9]\]", o.name)]
if _lods:
    print("dropping %d low-detail (LOD) copies: %s" % (len(_lods), ", ".join(o.name for o in _lods)))
    extras = [o for o in extras if o not in _lods]
    kept_objs = [o for o in kept_objs if o not in _lods]
    for o in _lods:
        bpy.data.objects.remove(o, do_unlink=True)
# Some rigging services (Meshy) bake the whole body into ONE new texture, which garbles the colors.
# When the rigged body has one material but the original body pieces have several, keep the rig only
# for its bone weights: the visible body is rebuilt from the original pieces (their own materials and
# UVs) with the weights copied from the nearest rigged-body vertex.
_orig_mats = {sl.material.name for o in kept_objs for sl in o.material_slots if sl.material}
_rig_mats = {sl.material.name for sl in body.material_slots if sl.material}
retexture = len(_orig_mats) >= 3 and len(_rig_mats) <= 1
if retexture:
    print("retexture: rigged body has %d material(s), original body pieces have %d: rebuilding the body from the original pieces"
          % (len(_rig_mats), len(_orig_mats)))
else:
    for o in kept_objs:
        bpy.data.objects.remove(o, do_unlink=True)

# 3. nearest-body-vertex lookup, trunk vertices only


def dominant_bone(vert):
    best = max(vert.groups, key=lambda g: g.weight)
    return body.vertex_groups[best.group].name


body_pts = [body.matrix_world @ v.co for v in body.data.vertices]
trunk_ids = [i for i, v in enumerate(body.data.vertices)
             if v.groups and dominant_bone(v).replace("mixamorig:", "") in TRUNK]
if not trunk_ids:
    sys.exit("ERROR: no trunk bone weights found on the Mixamo body (is it 'With Skin'?)")
tree = KDTree(len(trunk_ids))
for i in trunk_ids:
    tree.insert(body_pts[i], i)
tree.balance()


all_ids = [i for i, v in enumerate(body.data.vertices) if v.groups]
all_tree = KDTree(len(all_ids))
for i in all_ids:
    all_tree.insert(body_pts[i], i)
all_tree.balance()


def skin_candidate(o):
    """Per piece vertex: nearest body vertex (any bone). True if enough of them belong to non-trunk bones."""
    ids = [all_tree.find(v.co)[1] for v in o.data.vertices]
    counts = {}
    for i in ids:
        b = dominant_bone(body.data.vertices[i]).replace("mixamorig:", "")
        counts[b] = counts.get(b, 0) + 1
    off_trunk = sum(c for b, c in counts.items() if b not in TRUNK)
    return ids, len(counts) >= 2 and off_trunk >= SKIN_MIN_SHARE * len(ids)


def override_for(index, name):
    if str(index) in overrides:
        return overrides[str(index)]
    for key, value in overrides.items():
        if not key.isdigit() and key in name:
            return value
    return None


body_bbox = pc.bbox(body)
report_pieces, problems, bound = [], [], []
for idx, o in zip(extra_ids, extras):
    entry = {"index": idx, "name": o.name, "verts": len(o.data.vertices)}
    world = o.matrix_world.copy()
    o.parent = None
    o.matrix_world = Matrix.Identity(4)
    o.data.transform(move @ world)
    nearest = min((tree.find(v.co) for v in o.data.vertices), key=lambda r: r[2])
    bone = dominant_bone(body.data.vertices[nearest[1]])
    entry["distance"] = round(nearest[2], 4)
    forced = override_for(idx, o.name)
    skin_ids, can_skin = skin_candidate(o)
    mode = "rigid"
    if forced in ("skin", "rigid"):
        entry["override"] = forced
        mode = forced
    elif forced:
        bone, entry["override"] = forced, forced
    elif nearest[2] > FLOATING_DIST:
        entry["floating"] = True
        bone = FLOATING_BONE if floating_policy == "hips" else "drop"
    elif can_skin:
        mode = "skinned"
    if mode == "skinned" and entry.get("floating"):
        mode = "rigid"
    entry["mode"] = mode
    if bone == "drop":
        entry["bone"] = None
        entry["dropped"] = True
        bpy.data.objects.remove(o, do_unlink=True)
        print("piece #%d %d verts dropped" % (idx, entry["verts"]))
        report_pieces.append(entry)
        continue
    if not bone.startswith("mixamorig:"):
        bone = "mixamorig:" + bone
    if bone not in arm.data.bones:
        problems.append("piece #%d: bone %s does not exist in the skeleton" % (idx, bone))
    if mode == "skinned":
        entry["bone"] = None
        used = set()
        for v in o.data.vertices:
            for ge in body.data.vertices[skin_ids[v.index]].groups:
                if ge.weight > 0.001:
                    name = body.vertex_groups[ge.group].name
                    used.add(name)
                    g = o.vertex_groups.get(name) or o.vertex_groups.new(name=name)
                    g.add([v.index], ge.weight, "REPLACE")
        entry["bones"] = sorted(used)
        print("piece #%d %d verts mode=skinned (%d bones)" % (idx, entry["verts"], len(used)))
    else:
        entry["bone"] = bone
        print("piece #%d %d verts mode=rigid -> %s%s" % (idx, entry["verts"], bone, " (floating)" if entry.get("floating") else ""))
        group = o.vertex_groups.new(name=bone)
        group.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    o.parent = arm
    o.matrix_parent_inverse = arm.matrix_world.inverted()
    mod = o.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    bound.append(o)
    report_pieces.append(entry)

retex_count = 0
if retexture:
    for o in kept_objs:
        world = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = Matrix.Identity(4)
        o.data.transform(move @ world)
        for v in o.data.vertices:
            for ge in body.data.vertices[all_tree.find(v.co)[1]].groups:
                if ge.weight > 0.001:
                    name = body.vertex_groups[ge.group].name
                    g = o.vertex_groups.get(name) or o.vertex_groups.new(name=name)
                    g.add([v.index], ge.weight, "REPLACE")
        o.parent = arm
        o.matrix_parent_inverse = arm.matrix_world.inverted()
        mod = o.modifiers.new("Armature", "ARMATURE")
        mod.object = arm
        bound.append(o)
        retex_count += 1
    print("retexture: %d body pieces rebuilt with the original materials; the rigged body mesh is removed" % retex_count)
    bpy.data.objects.remove(body, do_unlink=True)

# the glb's wrapper empties are not needed any more
for o in list(scene.objects):
    if o.type == "EMPTY":
        bpy.data.objects.remove(o, do_unlink=True)

# 4. sanity checks
bpy.context.view_layer.update()
bones = list(arm.data.bones)
# the full Mixamo skeleton has 65 bones; a rig without the end bones and Spine1 (Meshy: 51) is fine
# as long as every essential bone is there
ESSENTIAL = ["Hips", "Spine", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
             "RightShoulder", "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot",
             "RightUpLeg", "RightLeg", "RightFoot"]
missing = [n for n in ESSENTIAL if "mixamorig:" + n not in arm.data.bones]
if len(bones) != EXPECTED_BONES and missing:
    problems.append("skeleton has %d bones, expected %d (missing essential: %s)" % (len(bones), EXPECTED_BONES, ", ".join(missing)))
if any(not b.name.startswith("mixamorig:") for b in bones):
    problems.append("some bones are not named mixamorig:*")
for o in bound:
    if not o.vertex_groups:
        problems.append("extra piece %s has no vertex group" % ascii(o.name))
    if not any(m.type == "ARMATURE" and m.object == arm for m in o.modifiers):
        problems.append("extra piece %s has no armature modifier" % ascii(o.name))
lo, hi = body_bbox
body_height = hi.z - lo.z
if abs(body_height - pc.TARGET_HEIGHT) > 0.1:
    problems.append("body height is %.2f m, expected about %.1f" % (body_height, pc.TARGET_HEIGHT))
meshes_total = len(pc.mesh_pieces())

report = {"original": glb, "rigged": rig_fbx, "output": dst, "prep_sidecar": prep_path,
          "scale": scale, "shift": list(shift), "floating_policy": floating_policy,
          "pieces": report_pieces, "retextured": retexture, "retextured_pieces": retex_count, "extras_bound": len(bound) - retex_count,
          "extras_skinned": sum(1 for e in report_pieces if e.get("mode") == "skinned"), "extras_dropped": len(extras) - (len(bound) - retex_count),
          "total_bones": len(bones), "total_meshes": meshes_total, "body_height": round(body_height, 4),
          "problems": problems, "ok": not problems}
os.makedirs(os.path.dirname(os.path.abspath(report_path)), exist_ok=True)
with open(report_path, "w") as f:
    json.dump(report, f, indent=1)
if problems:
    print("ATTACH FAILED:")
    for p in problems:
        print("  -", p)
    sys.exit("ERROR: %d check(s) failed, nothing exported. See %s" % (len(problems), report_path))

dst_abs = os.path.abspath(dst)
os.makedirs(os.path.dirname(dst_abs), exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=dst_abs, export_format="GLB", export_animations=False)
if not os.path.isfile(dst_abs):
    sys.exit("ERROR: export did not create " + dst)
print("ATTACH: %d bones, %d meshes, %d extras bound, %d dropped, body %.2f m | wrote %s, %s" % (
    len(bones), meshes_total, len(bound) - retex_count, len(extras) - (len(bound) - retex_count), body_height, dst, report_path))
