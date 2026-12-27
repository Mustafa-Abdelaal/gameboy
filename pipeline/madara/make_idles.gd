extends SceneTree
## Builds three clips into madara_anims.res from his own idle (legs and hips stay, so nothing pops):
## Madara_Idle_ArmsCrossed (arms folded, the pose of UAL2's Idle_FoldArms_Loop) and Madara_Idle_GunbaiShift
## (turns the fan in his hand, looks at it, then at the enemy, a small chuckle), and Madara_Heavy_SusanooSweep: he hardly
## moves while the Susanoo fights for him (docs/plans/madara-moves.md, the column "Madara"). Animation, not gameplay.
## Run after import, then grip_fingers.gd:  tools/godot.sh headless --script res://pipeline/madara/make_idles.gd

const DIR := "res://assets/characters/madara/"
const FPS := 30.0
## His heavy: seconds from its start to the first blade, and how long each blow stops him (hit-stop, frames of 60).
## The clip stands still for that long, so those frames are not in it.
const LEAD := 1.6
const STOPS := {0: 4, 32: 6, 84: 12}
const HEAVY_END := 144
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
	_save(made, &"Madara_Heavy_SusanooSweep", _build(_heavy_at(HEAVY_END), null, true))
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
## The heavy is exactly `seconds` long: the idle blends in after it.
func _build(seconds: float, folded: Animation, heavy := false) -> Animation:
	var anim := Animation.new()
	anim.length = seconds if heavy else ceilf(seconds / _idle.length) * _idle.length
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
		elif heavy:
			_command(at)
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


## Turns a bone the shortest way until its child lies in this direction of the body; `weight` 0 leaves it where it was.
func _aim(bone_name: String, child_name: String, towards: Vector3, weight: float) -> void:
	var bone := _skeleton.find_bone(bone_name)
	var from := _skeleton.get_bone_global_pose(bone)
	var along := (_skeleton.get_bone_global_pose(_skeleton.find_bone(child_name)).origin - from.origin).normalized()
	var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
	var turned := Quaternion.IDENTITY.slerp(Quaternion(along, towards.normalized()), weight)
	_skeleton.set_bone_pose_rotation(bone, parent.inverse() * turned * parent * _skeleton.get_bone_pose_rotation(bone))


## The second of the heavy clip at a frame of the plan's table (60 a second, 0 = the first blade lands).
func _heavy_at(frame: float) -> float:
	var lost := 0.0
	for blow: int in STOPS:
		lost += clampf(frame - blow, 0.0, STOPS[blow])
	return LEAD + (frame - lost) / 60.0


## Rises to 1 between two frames of the plan's table.
func _rise(at: float, from: float, to: float) -> float:
	return smoothstep(_heavy_at(from), _heavy_at(to), at)


func _command(at: float) -> void:
	# one hand comes up a little and stays, gives the last blow a small nod downward, then sinks
	var up := _rise(at, -92.0, -66.0)
	var down := _rise(at, 77.0, 84.0)
	var gone := _rise(at, 98.0, 124.0)
	var hand := up * (1.0 - gone)
	# his idle holds this arm out to the side, which reads as a wave: in the heavy it hangs, and only the forearm lifts
	var held := _rise(at, -96.0, -90.0)
	var fore := Vector3(0.30, 0.15, 0.94).slerp(Vector3(0.25, -0.55, 0.80), down)
	_aim("LeftUpperArm", "LeftLowerArm", Vector3(0.28, -0.95, 0.02).lerp(Vector3(0.30, -0.92, 0.18), hand), held)
	_aim("LeftLowerArm", "LeftHand", Vector3(0.16, -0.97, 0.20).lerp(fore, hand), held)
	_turn("LeftHand", Vector3.RIGHT, (-14.0 + 40.0 * down) * hand)
	# the shoulders go a little with each arm of the giant: left, right, then both
	var left := _rise(at, -16.0, -4.0) * (1.0 - _rise(at, 8.0, 24.0))
	var right := _rise(at, 12.0, 26.0) * (1.0 - _rise(at, 42.0, 58.0))
	_turn("Chest", Vector3.UP, 7.0 * left - 7.0 * right)
	_turn("Chest", Vector3.RIGHT, -3.0 * _rise(at, 44.0, 74.0) * (1.0 - _rise(at, 78.0, 84.0)))
	# head: tilted and a little away while it towers, to the enemy before the second blade, chin up under the X
	var away := _rise(at, -60.0, -36.0) * (1.0 - _rise(at, 10.0, 28.0))
	var chin := _rise(at, 42.0, 60.0) * (1.0 - _rise(at, 100.0, 130.0))
	_turn("Head", Vector3.UP, 13.0 * away - 5.0 * left + 5.0 * right)
	_turn("Head", Vector3.BACK, 6.0 * away)
	_turn("Head", Vector3.RIGHT, 4.0 * away - 9.0 * chin)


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
