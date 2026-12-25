"""One-time: cut the Face mesh with its mouth shapes out of Raiden Shogun's FBX into a small .glb.
blender -b --factory-startup --python tools/pipeline/mouth/export_source.py -- <RaidenShogun.fbx> <out.glb>"""
import sys
import bpy
from mathutils import Matrix

src, dst = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=src)
face = bpy.data.objects["Face"]
world = face.matrix_world.copy()
face.parent = None
face.modifiers.clear()
face.data.transform(world, shape_keys=True)  # the shape scripts read raw vertex places, so no node transform may be left
face.matrix_world = Matrix.Identity(4)
for other in list(bpy.data.objects):
    if other != face:
        bpy.data.objects.remove(other)
face.data.materials.clear()
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_apply=False, export_morph=True,
    export_morph_normal=True, export_morph_tangent=False, export_vertex_color="ACTIVE", export_all_vertex_colors=True)
