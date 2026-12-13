"""Turn an already-rigged .fbx/.blend/.vrm (or .glb) into one self-contained .glb, keeping bones, skin weights and textures.

Run (from the repo root, relative paths):
    tools/blender/run_blender.sh tools/blender/convert_to_glb.py in.{fbx,blend,vrm,glb} out.glb [--drop NAME ...]

--drop removes objects with that name (stray helper pieces). A plain .gltf does not need Blender: the
pipeline uses tools/pipeline/to_glb.py for it, which copies the file byte for byte.
"""
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pipeline_common as pc

USAGE = "usage: convert_to_glb.py in.{fbx,blend,vrm,glb} out.glb [--drop NAME ...]"
args = pc.script_args(USAGE)
drop = []
while "--drop" in args:
    k = args.index("--drop")
    if k + 1 >= len(args):
        sys.exit(USAGE)
    drop.append(args[k + 1])
    del args[k:k + 2]
if len(args) != 2:
    sys.exit(USAGE)
src, dst = args
pc.import_model(src)
for o in list(bpy.context.scene.objects):
    if o.name in drop or (o.type == "MESH" and o not in pc.mesh_pieces()):
        bpy.data.objects.remove(o, do_unlink=True)
os.makedirs(os.path.dirname(os.path.abspath(dst)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(dst), export_format="GLB", export_skins=True,
                          export_animations=False, export_apply=False, export_image_format="AUTO")
print("wrote", dst)
