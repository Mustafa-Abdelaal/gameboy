"""Physically turn a model about the vertical axis and save it as one .glb.

Run (from the repo root, relative paths):
    tools/blender/run_blender.sh tools/blender/turn_model.py in.{glb,fbx,blend,vrm} out.glb DEG

Used by the pipeline when the manifest has turn_y_degrees: Mixamo then rigs the turned model, and the
attach step reads the same turned file, so both see the same geometry.
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pipeline_common as pc

USAGE = "usage: turn_model.py in.{glb,fbx,blend,vrm} out.glb DEG"
args = pc.script_args(USAGE)
if len(args) != 3:
    sys.exit(USAGE)
src, dst, deg = args[0], args[1], float(args[2])
pc.import_model(src)
for o in bpy.context.scene.objects:
    if o.parent is None:
        o.rotation_mode = "XYZ"
        o.rotation_euler.z += math.radians(deg)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
os.makedirs(os.path.dirname(os.path.abspath(dst)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(dst), export_format="GLB", export_skins=True,
                          export_animations=False, export_apply=False, export_image_format="AUTO")
print("wrote", dst)
