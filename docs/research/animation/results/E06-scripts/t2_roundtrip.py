# T2. What an agent script in Blender looks like end to end, headless: import a repo model,
# key a 4-pose right-arm slash in MODEL-space terms (converted per bone, as pose_lib does),
# use Blender's own per-key easing (BACK = overshoot) on the strike, export GLB at 60 fps,
# and try a headless picture. Prints timings and what worked.
import bpy, sys, json, math, time
from mathutils import Quaternion, Vector
a = sys.argv[sys.argv.index("--")+1:]
path, bmap, outglb, outpng = a[:4]
ENGINES = a[4].split(",")
t0=time.time()
m = json.load(open(bmap))["map"]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=path)
arm = [o for o in bpy.data.objects if o.type=="ARMATURE"][0]
# glTF import may bring its own actions; start clean
arm.animation_data_clear()
scene = bpy.context.scene
scene.render.fps = 60
R0 = {}
def model_delta(hum, xyz):
    """Model-space Z,Y,X triple (degrees, recipe order) -> pose_bone quaternion (parent delta removed)."""
    bn = m[hum]; pb = arm.pose.bones[bn]; b = pb.bone
    Rb = (arm.matrix_world.to_3x3() @ b.matrix_local.to_3x3()).to_quaternion()
    x,y,z = [math.radians(v) for v in xyz]
    # Blender model axes after import: right = -X, up = +Z, forward = -Y (character faces -Y)
    d = Quaternion(Vector((1,0,0)), x) @ Quaternion(Vector((0,0,1)), y) @ Quaternion(Vector((0,-1,0)), z)
    return bn, Rb, d
keys = {  # frame: {humanoid: model-space triple}
  0:  {"RightUpperArm": (0,0,0),     "RightLowerArm": (0,0,0)},
  14: {"RightUpperArm": (-60,30,40), "RightLowerArm": (-70,0,0)},   # wind-up
  20: {"RightUpperArm": (-60,30,40), "RightLowerArm": (-70,0,0)},   # loaded wait
  26: {"RightUpperArm": (10,-70,-10),"RightLowerArm": (-5,0,0)},    # contact
  48: {"RightUpperArm": (0,0,0),     "RightLowerArm": (0,0,0)},     # recover
}
order = ["RightUpperArm","RightLowerArm"]
for f, pose in keys.items():
    # parent first, so the child delta is "extra on top of the parent", like a recipe
    accum = {}
    for hum in order:
        bn, Rb, d = model_delta(hum, pose[hum])
        pb = arm.pose.bones[bn]
        par = pb.parent.name if pb.parent else None
        dp = accum.get(par, Quaternion())
        accum[bn] = d @ dp if hum != "RightUpperArm" else d
        dd = accum[bn]
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Rb.inverted() @ dd @ Rb if hum=="RightUpperArm" else (Rb.inverted() @ dp.inverted() @ dd @ Rb)
        pb.keyframe_insert("rotation_quaternion", frame=f)
act = arm.animation_data.action
act.name = "E06_AgentSlash"
# Blender 4.4+ "slotted actions": F-curves live in a channelbag, not act.fcurves
try:
    fcs = list(act.fcurves)
    api = "action.fcurves"
except AttributeError:
    from bpy_extras import anim_utils
    cb = anim_utils.action_get_channelbag_for_slot(act, arm.animation_data.action_slot)
    fcs = list(cb.fcurves); api = "channelbag.fcurves (slotted actions)"
n=0
for fc in fcs:
    for kp in fc.keyframe_points:
        kp.interpolation = "BEZIER"
        if int(round(kp.co.x)) == 20:   # segment 20 -> 26 is the strike
            kp.interpolation = "BACK"; kp.easing = "EASE_OUT"; kp.back = 1.2; n+=1
scene.frame_start, scene.frame_end = 0, 48
t1=time.time()
bpy.ops.export_scene.gltf(filepath=outglb, export_format="GLB", export_animations=True,
    export_frame_range=True, export_force_sampling=True, export_animation_mode="ACTIONS")
t2=time.time()
info = {"fcurve_api": api, "strike_keys_set_to_BACK": n, "import_and_key_s": round(t1-t0,1), "export_s": round(t2-t1,1)}
# headless picture: Workbench, then EEVEE
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scene.collection.objects.link(cam)
cam.location = (0,-4.5,1.1); cam.rotation_euler = (math.radians(88),0,0); scene.camera = cam
scene.render.resolution_x, scene.render.resolution_y = 320, 320
scene.frame_set(26)
w = bpy.data.worlds.new("w"); scene.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.8,0.8,0.8,1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun","SUN")); sun.data.energy = 3; scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50),0,math.radians(20))
for eng in ENGINES:
    try:
        scene.render.engine = eng;
        if eng=="CYCLES": scene.cycles.device="CPU"; scene.cycles.samples=16
        scene.render.filepath = outpng.replace(".png", f"_{eng}.png")
        t=time.time(); bpy.ops.render.render(write_still=True); info[eng]=f"ok {time.time()-t:.1f}s"
    except Exception as e:
        info[eng] = "failed: " + str(e)[:160]
print("RESULT", json.dumps(info))
