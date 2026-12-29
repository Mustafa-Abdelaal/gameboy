extends SceneTree
## Builds four clips into madara_anims.res from Mydei's idle, the pose he waits in (they start and end in it, so nothing pops):
## Madara_Idle_Stand (the loop he waits in: he breathes and his weight goes slowly from leg to leg, `_alive`),
## Madara_Idle_ArmsCrossed (arms folded, the pose of UAL2's Idle_FoldArms_Loop) and Madara_Idle_GunbaiShift
## (turns the fan in his hand, looks at it, then at the enemy, a small chuckle), and Madara_Heavy_SusanooSweep: he leads
## the Susanoo with his free hand (docs/plans/madara-moves.md, the column "Madara"). Animation, not gameplay.
## Run after import, then grip_fingers.gd:  tools/godot.sh headless --script res://pipeline/madara/make_idles.gd
## With `-- heavy` at the end it builds only the heavy's clip and leaves the others as they are.

const DIR := "res://assets/characters/madara/"
const FPS := 30.0
const HEAVY_FPS := 60.0  # its blows are over in a few frames: at 30 poses a second they show corners
## His heavy: seconds from its start to the first blade, and how long each blow stops him (hit-stop, frames of 60).
## The clip nearly stands still for that long, so most of those frames are not in it.
const LEAD := 1.6
const STOPS := {0: 4, 40: 8, 92: 16}
const KEEPS := 0.4  # the share of his pace he goes on at in a stop: the `amount` of the hitstop cues
const HEAVY_END := 168
const STAND := 6.9  # his waiting loop: three rounds of Mydei's idle
const UPPER := ["Spine", "Chest", "UpperChest", "Neck", "Head", "Shoulder", "Arm", "Hand", "Thumb", "Index", "Middle", "Ring", "Little"]

var _skeleton: Skeleton3D
var _idle: Animation


func _init() -> void:
	var model := (load(DIR + "madara_model.tscn") as PackedScene).instantiate()
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	var imported := load(DIR + "madara_imported.res") as AnimationLibrary
	var made := load(DIR + "madara_anims.res") as AnimationLibrary
	_idle = imported.get_animation(&"Shared_mydei_idle")
	if not OS.get_cmdline_user_args().has("heavy"):  # `-- heavy`: only that clip, the others stay as they are
		_save_idles(made, imported)
	_save(made, &"Madara_Heavy_SusanooSweep", _build(_heavy_at(HEAVY_END), null, &"heavy"))
	print("saved: ", ResourceSaver.save(made, DIR + "madara_anims.res") == OK)
	model.free()
	quit()


func _save_idles(made: AnimationLibrary, imported: AnimationLibrary) -> void:
	var stand := _build(STAND, null, &"stand")
	stand.loop_mode = Animation.LOOP_LINEAR
	_save(made, &"Madara_Idle_Stand", stand)
	_save(made, &"Madara_Idle_ArmsCrossed", _build(7.6, imported.get_animation(&"Shared_ual2_Idle_FoldArms"), &"fold"))
	_save(made, &"Madara_Idle_GunbaiShift", _build(5.0, null, &"shift"))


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
func _build(seconds: float, folded: Animation, kind: StringName) -> Animation:
	var heavy := kind == &"heavy"
	var anim := Animation.new()
	anim.length = seconds if heavy else ceilf(seconds / _idle.length) * _idle.length
	var fps := HEAVY_FPS if heavy else FPS
	var rotations := {}  # bone index -> track
	var positions := {}
	for i in _idle.get_track_count():
		var type := _idle.track_get_type(i)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D:
			continue
		var track := anim.add_track(type)
		anim.track_set_path(track, _idle.track_get_path(i))
		if type == Animation.TYPE_ROTATION_3D:
			rotations[_skeleton.find_bone(_idle.track_get_path(i).get_subname(0))] = [track, i]
		else:
			positions[_skeleton.find_bone(_idle.track_get_path(i).get_subname(0))] = [track, i]
	for frame in int(anim.length * fps) + 1:
		var at := minf(frame / fps, anim.length)
		_skeleton.reset_bone_poses()
		for bone: int in positions:
			_skeleton.set_bone_pose_position(bone, _idle.position_track_interpolate(positions[bone][1], fmod(at, _idle.length)))
		for bone: int in rotations:
			_skeleton.set_bone_pose_rotation(bone, _idle.rotation_track_interpolate(rotations[bone][1], fmod(at, _idle.length)))
		if heavy:
			_command(at)
		else:
			var free := 1.0  # how much his arms hang free to sway
			if folded != null:
				_fold(folded, at, anim.length)
				free = 1.0 - _window(at, 0.1, 0.9, anim.length - 0.1, 0.9)
			elif kind == &"shift":
				_shift(at)
			_alive(at, anim.length, free)
		for bone: int in rotations:
			anim.rotation_track_insert_key(rotations[bone][0], at, _skeleton.get_bone_pose_rotation(bone))
		for bone: int in positions:
			anim.position_track_insert_key(positions[bone][0], at, _skeleton.get_bone_pose_position(bone))
	return anim


## A slow wave with `rounds` whole rounds in the clip, 0 at its start and end. `behind` is the part of a round it comes later.
func _wave(at: float, length: float, rounds: int, behind: float) -> float:
	return sin(TAU * (rounds * at / length - behind)) + sin(TAU * behind)


## He never stands like a statue: his weight goes from leg to leg, and spine, chest, head and arms each follow a little later.
func _alive(at: float, length: float, free: float) -> void:
	var rounds := roundi(length / 3.5)
	var breaths := roundi(length / 2.4)
	var sway := func(behind: float) -> float: return _wave(at, length, rounds, behind)
	var breath := func(behind: float) -> float: return _wave(at, length, breaths, behind)
	_settle(Vector3(0.012 * sway.call(0.0), -0.004 + 0.004 * cos(TAU * rounds * 2 * at / length) + 0.002 * breath.call(0.0), 0.005 * sway.call(0.2)),
			Quaternion(Vector3.UP, deg_to_rad(2.8 * sway.call(0.0))) * Quaternion(Vector3.BACK, deg_to_rad(1.2 * sway.call(0.1))))
	_turn("Spine", Vector3.BACK, -1.6 * sway.call(0.08))
	_turn("Chest", Vector3.RIGHT, -1.8 * breath.call(0.0))
	_turn("Chest", Vector3.UP, 1.4 * sway.call(0.14))
	_turn("UpperChest", Vector3.RIGHT, -0.9 * breath.call(0.06))
	_turn("Neck", Vector3.RIGHT, 1.0 * breath.call(0.14))
	_turn("Head", Vector3.RIGHT, 1.2 * breath.call(0.2))
	_turn("Head", Vector3.UP, -2.8 * sway.call(0.22))
	_turn("Head", Vector3.BACK, 1.2 * sway.call(0.3))
	# the open hand floats, the arm with the fan hangs heavy
	_turn("LeftUpperArm", Vector3.BACK, 2.2 * breath.call(0.12) * free)
	_turn("LeftLowerArm", Vector3.RIGHT, -3.0 * breath.call(0.22) * free)
	_turn("LeftHand", Vector3.RIGHT, 4.0 * breath.call(0.32) * free)
	_turn("RightUpperArm", Vector3.RIGHT, 1.8 * sway.call(0.15) * free)
	_turn("RightLowerArm", Vector3.RIGHT, -2.0 * sway.call(0.25) * free)
	_turn("RightHand", Vector3.RIGHT, 1.6 * sway.call(0.33) * free)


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
	return LEAD + (frame - lost * (1.0 - KEEPS)) / 60.0


## Rises to 1 between two frames of the plan's table.
func _rise(at: float, from: float, to: float) -> float:
	return smoothstep(_heavy_at(from), _heavy_at(to), at)


## How far he is in each blow at a second of the clip: x lifted, y struck, z driving on through it. Every window reaches into
## the next one, so nothing in him ever arrives and waits.
func _blows(at: float) -> Array[Vector3]:
	return [
		Vector3((0.35 * _rise(at, -62.0, -42.0) + 0.65 * _rise(at, -42.0, -24.0)) * (1.0 - _rise(at, -20.0, -7.0)),
				_rise(at, -19.0, -7.0) * (1.0 - _rise(at, 0.0, 12.0)), _rise(at, -10.0, 5.0) * (1.0 - _rise(at, 3.0, 16.0))),
		Vector3(_rise(at, 4.0, 21.0) * (1.0 - _rise(at, 24.0, 35.0)),
				_rise(at, 25.0, 35.0) * (1.0 - _rise(at, 40.0, 64.0)), _rise(at, 33.0, 48.0) * (1.0 - _rise(at, 48.0, 68.0))),
		Vector3((0.4 * _rise(at, 46.0, 66.0) + 0.6 * _rise(at, 60.0, 77.0)) * (1.0 - _rise(at, 81.0, 90.0)),
				_rise(at, 82.0, 90.0) * (1.0 - _rise(at, 116.0, 164.0)), _rise(at, 88.0, 112.0) * (1.0 - _rise(at, 116.0, 166.0))),
	]


## Degrees his trunk leans forward (x) and turns to his left (y). Back before a blow, forward with it, and a little further after.
func _trunk(at: float) -> Vector2:
	var b := _blows(at)
	return Vector2(-4.5 * b[0].x + 6.0 * b[0].y + 3.0 * b[0].z - 6.0 * b[1].x + 8.0 * b[1].y + 4.0 * b[1].z - 9.0 * b[2].x + 11.0 * b[2].y + 7.0 * b[2].z,
			9.0 * b[0].x - 10.0 * b[0].y - 4.0 * b[0].z - 10.0 * b[1].x + 12.0 * b[1].y + 4.0 * b[1].z - 5.0 * b[2].x + 3.0 * b[2].y + 5.0 * b[2].z)


func _command(at: float) -> void:
	# his free hand leads the giant: it lifts before each blow and falls just before the blade does, each time a little further. The trunk goes
	# first, then the upper arm, the forearm, the hand and the head, each a few hundredths of a second after the one before
	var share := func(b: Array[Vector3]) -> Vector2: return Vector2(0.8 * b[0].x + 0.9 * b[1].x + b[2].x, 0.65 * b[0].y + 0.8 * b[1].y + b[2].y)
	var gone := _rise(at, 122.0, 166.0)
	var hand := _rise(at, -94.0, -58.0) * (1.0 - gone)
	var here := _rise(at, -96.0, -66.0) * (1.0 - _rise(at, 136.0, 168.0))
	var arm: Vector2 = share.call(_blows(at))
	var elbow: Vector2 = share.call(_blows(at - 0.025))
	var wrist: Vector2 = share.call(_blows(at - 0.055))
	# he never stands like a statue: breath, and his weight going slowly from one leg to the other
	var breath := sin(at * TAU * 0.55)
	var sway := sin(at * TAU * 0.36 + 0.8)
	var late := sin(at * TAU * 0.36 + 0.2)
	var lean := _trunk(at + 0.03)
	_settle(Vector3(0.022 * sway * here, -(0.012 + 0.008 * breath + 0.0022 * absf(lean.x)) * here, 0.0022 * lean.x * here))
	# his idle holds this arm out to the side, which reads as a wave: in the heavy it hangs, and only the forearm lifts
	var held := _rise(at, -96.0, -72.0)
	var fore := Vector3(0.30, 0.15, 0.94).slerp(Vector3(0.40, 0.56, 0.73), elbow.x).slerp(Vector3(0.25, -0.60, 0.76), elbow.y)
	# before the second blow his trunk is turned away: the arm opens further, so that the hand is not in front of him
	var open: float = _blows(at - 0.025)[1].x
	fore = fore.slerp(Vector3(0.78, 0.50, 0.38), 0.8 * open)
	# before the first blow he lifts the open hand beside his shoulder: seen from in front of him, an arm that points forward does not rise
	fore = fore.slerp(Vector3(0.66, 0.74, 0.14), 0.8 * _blows(at - 0.025)[0].x)
	fore = (fore + Vector3(0.09 * late, 0.10 * breath, 0.0)).normalized()
	var upper := Vector3(0.30, -0.93, 0.10).lerp(Vector3(0.44, -0.78, 0.36), arm.x).lerp(Vector3(0.28, -0.90, 0.32), arm.y)
	upper = upper.lerp(Vector3(0.72, -0.62, 0.32), 0.8 * _blows(at)[1].x)
	upper = upper.lerp(Vector3(0.66, -0.56, 0.30), 0.8 * _blows(at)[0].x)
	upper += Vector3(0.05 * sway, 0.0, 0.05 * breath)
	_aim("LeftUpperArm", "LeftLowerArm", Vector3(0.28, -0.95, 0.02).lerp(upper, hand), held)
	_aim("LeftLowerArm", "LeftHand", Vector3(0.16, -0.97, 0.20).lerp(fore, hand), held)
	_turn("LeftHand", Vector3.RIGHT, (-14.0 - 16.0 * wrist.x + 44.0 * wrist.y + 5.0 * late) * hand)
	# the shoulders go with the giant's arms: left, right, then both
	_turn("Spine", Vector3.UP, 0.4 * lean.y)
	_turn("Spine", Vector3.RIGHT, 0.4 * lean.x)
	_turn("Spine", Vector3.BACK, 3.4 * sway * here)
	var chest := _trunk(at)
	_turn("Chest", Vector3.UP, 0.6 * chest.y + 4.0 * late * here)
	_turn("Chest", Vector3.RIGHT, 0.6 * chest.x + 3.0 * breath * here)
	# the arm with the fan hangs: it comes after the trunk
	_turn("RightUpperArm", Vector3.RIGHT, -0.35 * _trunk(at - 0.05).x + 1.5 * late * here)
	# head: tilted and a little away while it towers, to the enemy before the second blade, chin up under the X
	var away := _rise(at, -76.0, -30.0) * (1.0 - _rise(at, 8.0, 36.0))
	var chin := _rise(at, 46.0, 70.0) * (1.0 - _rise(at, 122.0, 164.0))
	var nod := _trunk(at - 0.03)
	_turn("Head", Vector3.UP, 13.0 * away - 0.7 * nod.y - 2.5 * late * here)
	_turn("Head", Vector3.BACK, 6.0 * away - 3.0 * late * here)
	_turn("Head", Vector3.RIGHT, 4.0 * away - 9.0 * chin - 0.6 * nod.x - 1.5 * breath * here)


## Moves his hips this far (metres), turns them about the body's axes and bends the legs so that both feet stay where they stood.
func _settle(moved: Vector3, turned := Quaternion.IDENTITY) -> void:
	var feet := {}
	for side: String in ["Left", "Right"]:
		feet[side] = _where(side + "Foot")
	var hips := _skeleton.find_bone("Hips")
	_skeleton.set_bone_pose_position(hips, _skeleton.get_bone_pose_position(hips) + moved)
	if turned != Quaternion.IDENTITY:
		_face("Hips", turned * _where("Hips").basis.get_rotation_quaternion())
	for side: String in feet:
		var top := _where(side + "UpperLeg").origin
		var knee := _where(side + "LowerLeg").origin
		var foot: Transform3D = feet[side]
		var a := top.distance_to(knee)
		var b := knee.distance_to(_where(side + "Foot").origin)
		var way := (foot.origin - top).limit_length((a + b) * 0.998)
		var line := way.normalized()
		var along := (way.length_squared() + a * a - b * b) / (2.0 * way.length())
		var out := knee - top  # the way the knee points already
		out = (out - line * out.dot(line)).normalized()
		_point(side + "UpperLeg", side + "LowerLeg", top + line * along + out * sqrt(maxf(a * a - along * along, 0.0)))
		_point(side + "LowerLeg", side + "Foot", top + way)
		_face(side + "Foot", foot.basis.get_rotation_quaternion())


## Where a bone is in its pose. Worked out here: a skeleton that no frame has drawn yet still answers with its rest.
func _where(bone_name: String) -> Transform3D:
	var bone := _skeleton.find_bone(bone_name)
	var at := Transform3D.IDENTITY
	while bone >= 0:
		at = _skeleton.get_bone_pose(bone) * at
		bone = _skeleton.get_bone_parent(bone)
	return at


func _point(bone_name: String, child_name: String, goal: Vector3) -> void:
	var from := _where(bone_name)
	var along := (_where(child_name).origin - from.origin).normalized()
	_face(bone_name, Quaternion(along, (goal - from.origin).normalized()) * from.basis.get_rotation_quaternion())


func _face(bone_name: String, turned: Quaternion) -> void:
	var bone := _skeleton.find_bone(bone_name)
	var parent := _skeleton.get_bone_parent(bone)
	var above := _where(_skeleton.get_bone_name(parent)).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	_skeleton.set_bone_pose_rotation(bone, above.inverse() * turned)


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
