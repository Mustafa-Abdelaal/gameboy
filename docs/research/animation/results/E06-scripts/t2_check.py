import bpy, sys, json
a = sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 60
bpy.ops.import_scene.gltf(filepath=a[0])
arm = [o for o in bpy.data.objects if o.type=="ARMATURE"][0]
ad = arm.animation_data
print("ACTIONS", [x.name for x in bpy.data.actions], "assigned", ad.action.name if ad and ad.action else None)
sc = bpy.context.scene
print("FPS", sc.render.fps, "range", sc.frame_start, sc.frame_end)
for f in range(0,49,2):
    sc.frame_set(f)
    h = arm.matrix_world @ arm.pose.bones["Wrist_R"].head
    print("F", f, [round(v,3) for v in h])
