# tools/storm/blender.sh ../../pipeline/giorno/restand.py <clips on the big pack's body.glb> <real body.glb>
# A copy of pipeline/dio/restand.py. Giorno's and Gold Experience's clips only come in the big pack, fitted to the body that pack puts in
# his place, so on his real body the legs and elbows fold the wrong way. This moves each clip across: every bone turns
# from its resting pose by as much as the same bone does on the other body. Rewrites the second .glb, prints REACH lines.
import sys

import bpy
from mathutils import Matrix, Vector

source_file, target_file = sys.argv[sys.argv.index('--') + 1:][:2]
bpy.ops.wm.read_homefile(use_empty=True)
sc = bpy.context.scene
sc.render.fps = 30


def load(path):
    before_objects, before_actions = set(bpy.data.objects), set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=path)
    arm = next(o for o in set(bpy.data.objects) - before_objects if o.type == 'ARMATURE')
    for track in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(track)
    arm.animation_data.action = None
    return arm, list(set(bpy.data.actions) - before_actions), set(bpy.data.objects) - before_objects


def play(arm, action, frame):
    arm.animation_data.action = action
    if action.slots:
        arm.animation_data.action_slot = action.slots[0]
    sc.frame_set(frame)
    bpy.context.view_layer.update()


source, source_actions, source_objects = load(source_file)
clips = {a.name.split('_Armature')[0]: a for a in source_actions}
target, old_actions, _ = load(target_file)
for a in old_actions:
    bpy.data.actions.remove(a)

bones = []  # parents before their children


def walk(bone):
    bones.append(bone)
    for child in bone.children:
        walk(child)


for bone in target.data.bones:
    if not bone.parent:
        walk(bone)
# the hips and everything above them also move from place to place
carriers = set()
b = target.data.bones['pelvis']
while b:
    carriers.add(b.name)
    b = b.parent
size = target.data.bones['pelvis'].head_local.length / source.data.bones['pelvis'].head_local.length
print('SIZE', round(size, 3), 'shared bones', sum(1 for b in bones if b.name in source.data.bones), 'of', len(bones))

made = {}
for name, action in sorted(clips.items()):
    new = bpy.data.actions.new('new_' + name)
    first, last = (int(f) for f in action.frame_range)
    keys = []
    for frame in range(first, last + 1):
        play(source, action, frame)
        placed = {}
        row = {}
        for bone in bones:
            rest = bone.matrix_local
            parent = placed[bone.parent.name] @ bone.parent.matrix_local.inverted() @ rest if bone.parent else rest
            wanted = parent.copy()
            if bone.name in source.data.bones:
                other = source.data.bones[bone.name]
                posed = source.pose.bones[bone.name].matrix
                turn = posed.to_quaternion() @ other.matrix_local.to_quaternion().inverted() @ rest.to_quaternion()
                place = parent.translation
                if bone.name in carriers:
                    place = rest.translation + (posed.translation - other.matrix_local.translation) * size
                wanted = Matrix.LocRotScale(place, turn, Vector((1, 1, 1)))
            placed[bone.name] = wanted
            basis = parent.inverted() @ wanted
            row[bone.name] = (basis.to_translation(), basis.to_quaternion())
        keys.append((frame, row))
    made[name] = (new, keys)

# the source body has done its work: only the real one goes into the file
for o in list(source_objects):
    bpy.data.objects.remove(o)
for a in source_actions:
    bpy.data.actions.remove(a)

for name, (action, keys) in made.items():
    action.name = name
    target.animation_data.action = action
    previous = {}
    for frame, row in keys:
        for bone_name, (place, turn) in row.items():
            pose_bone = target.pose.bones[bone_name]
            pose_bone.rotation_mode = 'QUATERNION'
            if bone_name in previous:
                turn.make_compatible(previous[bone_name])
            previous[bone_name] = turn
            pose_bone.location = place
            pose_bone.rotation_quaternion = turn
            pose_bone.keyframe_insert('location', frame=frame)
            pose_bone.keyframe_insert('rotation_quaternion', frame=frame)
    reach = []
    for frame, row in keys:
        play(target, action, frame)
        hips = target.pose.bones['pelvis'].head.y
        reach.append(hips - min(target.pose.bones[side + ' hand'].head.y for side in 'lr'))
    print('REACH', name, 'frames', len(keys) - 1, 'peak', reach.index(max(reach)), round(max(reach), 2))
    track = target.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 0, action)
    if action.slots:
        strip.action_slot = action.slots[0]
    strip.extrapolation = 'NOTHING'
    target.animation_data.action = None

for pose_bone in target.pose.bones:
    pose_bone.location = (0, 0, 0)
    pose_bone.rotation_quaternion = (1, 0, 0, 0)
bpy.ops.export_scene.gltf(filepath=target_file, export_format='GLB', export_animation_mode='NLA_TRACKS',
                          export_force_sampling=True, export_optimize_animation_size=False)
print('SAVED', target_file)
