"""Turn a Wavefront .obj (plus its .mtl and PNG textures) into one self-contained .glb with colors.

Run (from the repo root, relative paths):
    tools/blender/run_blender.sh tools/blender/obj_to_glb.py in.obj out.glb [--turn-y DEG]

Blender's OBJ importer does not find the textures on its own, so this script reads the .mtl, links every
material's diffuse picture (map_Kd) to Base Color by hand, and exports a .glb with the pictures inside.
--turn-y turns the model about the vertical axis (180 = the model faced away from the camera).
A missing texture file prints an ERROR line (and exits 1 after exporting anyway).
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pipeline_common as pc

USAGE = "usage: obj_to_glb.py in.obj out.glb [--turn-y DEG]"
args = pc.script_args(USAGE)
turn = 0.0
if "--turn-y" in args:
    k = args.index("--turn-y")
    if k + 1 >= len(args):
        sys.exit(USAGE)
    turn = float(args[k + 1])
    del args[k:k + 2]
if len(args) != 2:
    sys.exit(USAGE)
src, dst = os.path.abspath(args[0]), os.path.abspath(args[1])
if not os.path.isfile(src):
    sys.exit("ERROR: file not found: " + src)
folder = os.path.dirname(src)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=src)

# find the .mtl: the 'mtllib' line of the obj, else <stem>.mtl
mtl_name = None
for line in open(src, errors="ignore"):
    if line.startswith("mtllib"):
        mtl_name = line[6:].strip()
        break
mtl_path = os.path.join(folder, mtl_name) if mtl_name else os.path.splitext(src)[0] + ".mtl"
tex_of = {}  # material name -> picture file name
cur = None
if os.path.isfile(mtl_path):
    for line in open(mtl_path, errors="ignore"):
        p = line.split()
        if not p:
            continue
        if p[0] == "newmtl":
            cur = " ".join(p[1:])
        elif p[0] == "map_Kd" and cur:
            tex_of[cur] = " ".join(p[1:])
else:
    print("WARNING: no .mtl file found next to the obj: " + mtl_path)

missing = []
done = 0
for mat in bpy.data.materials:
    png = tex_of.get(mat.name)
    if not png:
        continue
    path = os.path.abspath(os.path.join(folder, png.replace("\\", "/")))
    if not os.path.isfile(path):
        missing.append(path)
        continue
    if not mat.use_nodes:
        mat.use_nodes = True
    bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        continue
    img = bpy.data.images.load(path, check_existing=True)
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = img
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    done += 1
print("TEXTURED %d of %d materials" % (done, len(bpy.data.materials)))

if turn:
    for o in bpy.context.scene.objects:
        o.rotation_euler.z += math.radians(turn)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    print("turned %g degrees about the vertical axis" % turn)

os.makedirs(os.path.dirname(dst), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_image_format="AUTO")
print("wrote", dst)
if missing:
    print("ERROR: %d texture file(s) missing, the model has no color there:" % len(missing))
    for p in missing:
        print("  " + p)
    sys.exit(1)
