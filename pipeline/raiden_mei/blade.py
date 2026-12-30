"""Cuts the bare blade out of the sheathed katana: hilt, guard and the thin blade that sits inside the sheath.
Run: blender -b -P pipeline/raiden_mei/blade.py  (from the project folder)"""
import os

import bmesh
import bpy

SRC = os.path.abspath("assets/weapons/raiden_mei_katana/raiden_mei_katana.glb")
OUT = os.path.abspath("assets/weapons/raiden_mei_katana/raiden_mei_katana_blade.glb")
HILT_END = 0.24   # along the sword (file units): everything ending before this is hilt and guard
BLADE_THICK = 0.0055  # the blade's parts are thinner than the sheath and its cord

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
obj = next(o for o in bpy.data.objects if o.type == "MESH")
mesh = bmesh.new()
mesh.from_mesh(obj.data)
seen, drop = set(), []
mesh.verts.ensure_lookup_table()
for start in mesh.verts:
    if start in seen:
        continue
    part, todo = [], [start]
    seen.add(start)
    while todo:
        v = todo.pop()
        part.append(v)
        for e in v.link_edges:
            w = e.other_vert(v)
            if w not in seen:
                seen.add(w)
                todo.append(w)
    pts = [obj.matrix_world @ v.co for v in part]
    far = max(p.z for p in pts)  # after import the sword lies along Z, its tip up
    thick = max(abs(p.x) for p in pts)
    short = far - min(p.z for p in pts) < 0.1
    if far > HILT_END and (thick > BLADE_THICK or short):
        drop.extend(part)
bmesh.ops.delete(mesh, geom=drop, context="VERTS")
mesh.to_mesh(obj.data)
obj.data.update()
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB")

# a side view to look at
scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.color_type = "TEXTURE"
scene.render.resolution_x, scene.render.resolution_y = 400, 1600
cam = bpy.data.cameras.new("c")
cam.type = "ORTHO"
cam.ortho_scale = 2.0
co = bpy.data.objects.new("c", cam)
scene.collection.objects.link(co)
scene.camera = co
co.location = (5.0, 0.0, 0.6)
co.rotation_euler = (1.5708, 0.0, 1.5708)
scene.render.filepath = os.environ.get("BLADE_PICTURE", "/tmp/blade.png")
bpy.ops.render.render(write_still=True)
