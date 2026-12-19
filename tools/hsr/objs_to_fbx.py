"""Pack the OBJ meshes made by export_welt_effects.py into one FBX per original game file (Blender).

Run from the repo root, relative paths only:
  tools/blender/run_blender.sh tools/hsr/objs_to_fbx.py assets/effects/welt/meshes_obj_tmp assets/effects/welt/meshes [manifest.tsv]
Groups OBJ files by the source .fbx name in tools/hsr/welt_effects_manifest.tsv, so
eff_model_ripple_circle_01.fbx holds Eff_Model_Ripple_Circle_01, _Alpha and _Uv as separate objects.
The mesh data is exactly what the game stores (no axis change is applied on top of Blender's defaults).
"""
import collections, os, sys
import bpy

obj_dir, out_dir = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(out_dir, exist_ok=True)
groups = collections.OrderedDict()
manifest = (sys.argv[sys.argv.index("--") + 3:] or ["tools/hsr/welt_effects_manifest.tsv"])[0]
for line in open(manifest):
    k, name, cont, block = line.rstrip("\n").split("\t")
    if k == "mesh" and os.path.exists(os.path.join(obj_dir, name + ".obj")):
        groups.setdefault(os.path.basename(cont), [])
        if name not in groups[os.path.basename(cont)]:
            groups[os.path.basename(cont)].append(name)
for fbx, names in groups.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for n in names:
        bpy.ops.wm.obj_import(filepath=os.path.join(obj_dir, n + ".obj"))
        for o in bpy.context.selected_objects:
            o.name = n; o.data.name = n
    bpy.ops.export_scene.fbx(filepath=os.path.join(out_dir, fbx), use_selection=False, add_leaf_bones=False)
    print("wrote", fbx, names)
