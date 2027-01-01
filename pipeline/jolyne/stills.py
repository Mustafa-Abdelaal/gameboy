# tools/storm/blender.sh ../../pipeline/jolyne/stills.py <out folder> <name=file.glb>...
# Five stills of every clip in an exported .glb, to check the pose after restand.py.
import os
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:]
out = args[0]
for name, path in (a.split('=') for a in args[1:]):
    bpy.ops.wm.read_homefile(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = 30
    bpy.ops.import_scene.gltf(filepath=path)
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    for t in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(t)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 3.0
    sc.render.engine = 'BLENDER_WORKBENCH'
    sh = sc.display.shading
    sh.light, sh.color_type, sh.background_type = 'FLAT', 'TEXTURE', 'VIEWPORT'
    sh.background_color = (0.18, 0.2, 0.24)
    sc.view_settings.view_transform = 'Standard'
    sc.render.resolution_x = sc.render.resolution_y = 300
    d = Vector((0.7, -1, 0.1)).normalized()
    cam.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    hips = arm.pose.bones['pelvis']
    for act in list(bpy.data.actions):
        arm.animation_data.action = act
        if act.slots:
            arm.animation_data.action_slot = act.slots[0]
        first, last = act.frame_range
        for i in range(5):
            sc.frame_set(int(first + (last - first) * i / 5))
            bpy.context.view_layer.update()
            at = arm.matrix_world @ hips.head
            cam.location = Vector((at.x, at.y, 1.0)) + d * 20
            sc.render.filepath = os.path.join(out, '%s_%s_%d.png' % (name, act.name.split('_Armature')[0], i))
            bpy.ops.render.render(write_still=True)
