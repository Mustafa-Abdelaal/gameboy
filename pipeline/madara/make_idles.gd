extends SceneTree
## Builds his two waiting clips into madara_anims.res from his own idle (legs and hips stay, so nothing pops):
## Madara_Idle_ArmsCrossed (arms folded, the pose of UAL2's Idle_FoldArms_Loop) and Madara_Idle_GunbaiShift
## (turns the fan in his hand, looks at it, then at the enemy, a small chuckle). Animation, not gameplay.
## Run after import, then grip_fingers.gd:  tools/godot.sh headless --script res://pipeline/madara/make_idles.gd

const DIR := "res://assets/characters/madara/"
const FPS := 30.0
const UPPER := ["Spine", "Chest", "UpperChest", "Neck", "Head", "Shoulder", "Arm", "Hand", "Thumb", "Index", "Middle", "Ring", "Little"]

var _skeleton: Skeleton3D
var _idle: Animation


func _init() -> void:
	var model := (load(DIR + "madara_model.tscn") as PackedScene).instantiate()
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	var imported := load(DIR + "madara_imported.res") as AnimationLibrary
	var made := load(DIR + "madara_anims.res") as AnimationLibrary
	_idle = imported.get_animation(&"Shared_mydei_idle")
	_save(made, &"Madara_Idle_ArmsCrossed", _build(7.6, imported.get_animation(&"Shared_ual2_Idle_FoldArms")))
	_save(made, &"Madara_Idle_GunbaiShift", _build(5.0, null))
	print("saved: ", ResourceSaver.save(made, DIR + "madara_anims.res") == OK)
	model.free()
	quit()


func _save(library: AnimationLibrary, clip: StringName, anim: Animation) -> void:
	if library.has_animation(clip):
		library.remove_animation(clip)
	library.add_animation(clip, anim)
	print(clip, " ", anim.length, " s")


## 0 before `from`, eases to 1 over `rise`, back to 0 over `fall` ending at `until`.
func _window(t: float, from: float, rise: float, until: float, fall: float) -> float:
	return smoothstep(from, from + rise, t) * (1.0 - smoothstep(until - fall, until, t))


## A copy of his idle at least `seconds` long (whole loops, so it ends where the idle starts), changed per frame.
func _build(seconds: float, folded: Animation) -> Animation:
	var anim := Animation.new()
	anim.length = ceilf(seconds / _idle.length) * _idle.length
	var rotations := {}  # bone index -> track
	for i in _idle.get_track_count():
		var type := _idle.track_get_type(i)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D:
			continue
		var track := anim.add_track(type)
		anim.track_set_path(track, _idle.track_get_path(i))
		if type == Animation.TYPE_ROTATION_3D:
			rotations[_skeleton.find_bone(_idle.track_get_path(i).get_subname(0))] = [track, i]
		else:
			for frame in int(anim.length * FPS) + 1:
				var at := minf(frame / FPS, anim.length)
				anim.position_track_insert_key(track, at, _idle.position_track_interpolate(i, fmod(at, _idle.length)))
	for frame in int(anim.length * FPS) + 1:
		var at := minf(frame / FPS, anim.length)
		_skeleton.reset_bone_poses()
		for bone: int in rotations:
			_skeleton.set_bone_pose_rotation(bone, _idle.rotation_track_interpolate(rotations[bone][1], fmod(at, _idle.length)))
		if folded != null:
			_fold(folded, at, anim.length)
		else:
			_shift(at)
		for bone: int in rotations:
			anim.rotation_track_insert_key(rotations[bone][0], at, _skeleton.get_bone_pose_rotation(bone))
	return anim


func _fold(folded: Animation, at: float, length: float) -> void:
	var weight := _window(at, 0.1, 0.9, length - 0.1, 0.9)
	for i in folded.get_track_count():
		if folded.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var bone_name := String(folded.track_get_path(i).get_subname(0))
		if not UPPER.any(func(part: String) -> bool: return bone_name.contains(part)):
			continue
		var bone := _skeleton.find_bone(bone_name)
		if bone >= 0:
			var pose := folded.rotation_track_interpolate(i, fmod(at, folded.length))
			_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_pose_rotation(bone).slerp(pose, weight))
	# He turns his head a little away after the glance.
	_turn("Head", Vector3.UP, 14.0 * _window(at, 5.2, 0.6, 6.8, 0.6))


## Turns a bone about an axis of the body (x his left, y up, z forward), on top of its pose.
func _turn(bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone := _skeleton.find_bone(bone_name)
	if bone < 0 or is_zero_approx(degrees):
		return
	var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
	var local := _skeleton.get_bone_pose_rotation(bone)
	_skeleton.set_bone_pose_rotation(bone, parent.inverse() * Quaternion(axis, deg_to_rad(degrees)) * parent * local)


func _shift(at: float) -> void:
	var lift := _window(at, 0.2, 0.7, 3.4, 0.8)  # the fan comes up
	var turn := _window(at, 0.8, 0.4, 2.4, 0.5)  # and turns over in the hand
	var look_at_fan := _window(at, 0.5, 0.5, 2.3, 0.5)
	var chuckle := _window(at, 2.8, 0.2, 3.8, 0.3)
	var bob := sin((at - 2.8) * TAU * 3.5) * chuckle
	_turn("RightUpperArm", Vector3.RIGHT, -14.0 * lift)
	_turn("RightLowerArm", Vector3.RIGHT, -62.0 * lift)
	var hand := _skeleton.find_bone("RightHand")
	_skeleton.set_bone_pose_rotation(hand, _skeleton.get_bone_pose_rotation(hand) * Quaternion(Vector3.UP, deg_to_rad(75.0 * turn)))
	_turn("Chest", Vector3.RIGHT, 1.6 * bob)
	_turn("Head", Vector3.RIGHT, 14.0 * look_at_fan + 2.2 * bob)
	_turn("Head", Vector3.UP, -22.0 * look_at_fan)
	_turn("Head", Vector3.BACK, 5.0 * chuckle)
