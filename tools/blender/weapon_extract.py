"""List the meshes of a Star Rail *_Model_Others.fbx, or save one of them as its own .glb (a held weapon).

Run (from the repo root, relative paths):
    tools/blender/run_blender.sh tools/blender/weapon_extract.py list  <Others.fbx>
    tools/blender/run_blender.sh tools/blender/weapon_extract.py save  <Others.fbx> <MeshName> <out.glb>

`list` prints one line per mesh:  WEAPON_MESH <name> <vertex count> <size x y z in file units>
`save` keeps only the named mesh (its own transform baked in, no parent, no bones), with its own origin, so the
result is in metres (a mesh under 0.1 m is multiplied by 100, as for the hero) and has no picture yet
(apply_textures.py gives it one). Used by tools/pipeline/weapon_setup.py.
"""
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pipeline_common as pc

USAGE = "usage: weapon_extract.py list <Others.fbx> | save <Others.fbx> <MeshName> <out.glb>"
args = pc.script_args(USAGE)
if len(args) < 2 or args[0] not in ("list", "save") or (args[0] == "save" and len(args) != 4):
    sys.exit(USAGE)
pc.import_model(args[1])
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
if args[0] == "list":
    for o in meshes:
        d = o.dimensions
        print("WEAPON_MESH %s %d %.4f %.4f %.4f" % (o.name, len(o.data.vertices), d.x, d.y, d.z))
    print("WEAPON_COUNT %d" % len(meshes))
    sys.exit(0)
name, out = args[2], args[3]
keep = [o for o in meshes if o.name == name]
if not keep:
    sys.exit("ERROR: no mesh named %s (have: %s)" % (name, ", ".join(o.name for o in meshes)))
for o in list(bpy.context.scene.objects):
    if o not in keep:
        bpy.data.objects.remove(o, do_unlink=True)
o = keep[0]
bpy.ops.object.select_all(action="DESELECT")
o.select_set(True)
bpy.context.view_layer.objects.active = o
for mod in list(o.modifiers):  # an armature modifier would pull the bones into the export
    o.modifiers.remove(mod)
o.parent = None
# the file is in centimetres under a 0.01 scale: like the hero's mesh, a mesh under 0.1 m is brought to metres (x100)
if max(o.dimensions) < 0.1:
    o.scale = tuple(v * 100.0 for v in o.scale)
    print("WEAPON_SCALED 100")
bpy.context.view_layer.update()
bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
o.location = (0.0, 0.0, 0.0)  # the mesh keeps its own origin (the grip), wherever the file laid it out
os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(out), export_format="GLB", export_skins=False,
                          export_animations=False, export_apply=False, use_selection=True)
print("wrote", out)
