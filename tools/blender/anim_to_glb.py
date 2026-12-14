"""Turn an animation file Godot cannot read (.bvh, or a .blend with an animated armature) into a .glb that
keeps the skeleton and the animation. Used by tools/anim/import_clip.sh.

    tools/blender/run_blender.sh tools/blender/anim_to_glb.py in.{bvh,blend} out.glb
"""
import os
import sys

import bpy

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if len(args) != 2:
    sys.exit("usage: anim_to_glb.py in.{bvh,blend} out.glb")
src, dst = args
ext = os.path.splitext(src)[1].lower()
if ext == ".bvh":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_anim.bvh(filepath=os.path.abspath(src), axis_forward="-Z", axis_up="Y", global_scale=0.01,
                             update_scene_fps=True, update_scene_duration=True)
elif ext == ".blend":
    bpy.ops.wm.open_mainfile(filepath=os.path.abspath(src))
else:
    sys.exit("unsupported: " + ext)
if not any(o.type == "ARMATURE" for o in bpy.context.scene.objects):
    sys.exit("no armature in the file")
os.makedirs(os.path.dirname(os.path.abspath(dst)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(dst), export_format="GLB", export_animations=True,
                          export_skins=True, export_apply=False)
print("wrote", dst)
