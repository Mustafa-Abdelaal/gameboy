# T1. For each model: the Blender pose-bone rotation (bone-local Euler XYZ, degrees) that
# raises the right upper arm 90 degrees forward in MODEL space (the same thing as the recipe
# triple [-90,0,0] on R_UpperArm, sign aside). If these differ per model, a script that writes
# Blender rotations directly must work out each rig's bone axes first.
import bpy, sys, json, math
from mathutils import Quaternion, Vector, Matrix
args = sys.argv[sys.argv.index("--")+1:]
out = {}
for pair in args:
    path, bmap = pair.split("::")
    m = json.load(open(bmap))["map"]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    arm = [o for o in bpy.data.objects if o.type=="ARMATURE"][0]
    res = {}
    for hum in ("RightUpperArm","RightLowerArm","Spine","Head"):
        bn = m.get(hum)
        if not bn or bn not in arm.data.bones: res[hum]=None; continue
        b = arm.data.bones[bn]
        # model space: Blender world after glTF import (Z up). Character faces -Y in Blender
        # after import of a +Z-forward glTF. Model "right" = -X in Godot = -X here too.
        R = (arm.matrix_world.to_3x3() @ b.matrix_local.to_3x3()).to_quaternion()
        d = Quaternion(Vector((1,0,0)), math.radians(-90))  # pitch about model left-right axis
        local = R.inverted() @ d @ R          # delta expressed in the bone's own axes
        e = local.to_euler("XYZ")
        res[hum] = {"bone": bn, "euler_xyz_deg": [round(math.degrees(v),1) for v in e],
                    "bone_y_axis_world": [round(v,2) for v in (R @ Vector((0,1,0)))]}
    out[path.split("/")[-1]] = res
print("RESULT", json.dumps(out))
