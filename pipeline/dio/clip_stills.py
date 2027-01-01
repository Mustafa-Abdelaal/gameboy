# tools/storm/blender.sh ../../pipeline/dio/clip_stills.py <model with clips.glb> <folder> <name>
# One sheet of still pictures per clip (eight moments, camera a little to the side of the front), saved as
# <folder>/<name>_<clip>.png. For looking for broken poses and pictures without starting the game.
import os
import sys

import bpy
from mathutils import Vector

model, folder, who = sys.argv[sys.argv.index('--') + 1:][:3]
COUNT, SIZE, COLUMNS = 8, 360, 4
bpy.ops.wm.read_homefile(use_empty=True)
sc = bpy.context.scene
sc.render.fps = 30
bpy.ops.import_scene.gltf(filepath=model)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
for track in list(arm.animation_data.nla_tracks):
    arm.animation_data.nla_tracks.remove(track)
for o in bpy.data.objects:
    if o.type == 'MESH' and not o.find_armature() and not o.parent:
        o.hide_render = True
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 3.0
look = Vector((0.5, -1, 0.15)).normalized()
cam.location = Vector((0, 0, 1.1)) + look * 20
cam.rotation_euler = look.to_track_quat('Z', 'Y').to_euler()
bpy.ops.mesh.primitive_plane_add(size=1.6)
floor = bpy.data.materials.new('floor')
floor.diffuse_color = (0.35, 0.35, 0.4, 1)
bpy.context.object.data.materials.append(floor)
sc.render.engine = 'BLENDER_WORKBENCH'
shading = sc.display.shading
shading.light = 'FLAT'
shading.color_type = 'TEXTURE'
shading.background_type = 'VIEWPORT'
shading.background_color = (0.18, 0.2, 0.24)
sc.view_settings.view_transform = 'Standard'
sc.render.resolution_x = sc.render.resolution_y = SIZE
os.makedirs(folder, exist_ok=True)
for action in sorted(bpy.data.actions, key=lambda a: a.name):
    name = action.name.split('_Armature')[0]
    arm.animation_data.action = action
    if action.slots:
        arm.animation_data.action_slot = action.slots[0]
    first, last = (int(f) for f in action.frame_range)
    rows = (COUNT + COLUMNS - 1) // COLUMNS
    sheet = bpy.data.images.new(name, SIZE * COLUMNS, SIZE * rows)
    pixels = [0.0] * (SIZE * COLUMNS * SIZE * rows * 4)
    for i in range(COUNT):
        sc.frame_set(first + round((last - first) * i / (COUNT - 1)))
        sc.render.filepath = os.path.join(bpy.app.tempdir, 'one.png')
        bpy.ops.render.render(write_still=True)
        one = bpy.data.images.load(sc.render.filepath)
        data = one.pixels[:]
        left, bottom = (i % COLUMNS) * SIZE, (rows - 1 - i // COLUMNS) * SIZE
        for y in range(SIZE):
            at = ((bottom + y) * SIZE * COLUMNS + left) * 4
            pixels[at:at + SIZE * 4] = data[y * SIZE * 4:(y + 1) * SIZE * 4]
        bpy.data.images.remove(one)
    sheet.pixels = pixels
    sheet.filepath_raw = os.path.join(folder, '%s_%s.png' % (who, name))
    sheet.file_format = 'PNG'
    sheet.save()
    print('SHEET', sheet.filepath_raw, 'frames', last - first)
