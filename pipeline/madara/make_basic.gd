extends "res://pipeline/madara/make_light.gd"
## Builds Madara_Basic_GunbaiStrike into madara_anims.res: his basic, one sweep of the war fan (60 frames a second, 0 = the
## fan hits). Shot table: pipeline/madara/basic/shot-table.md. Animation, not gameplay.
## One movement instead of stitched pieces: his upper body is a borrowed sword swing played along ONE curve that never stops
## or turns back (SWING), with the hips ahead of the chest and the chest ahead of the arms (BEHIND). His feet have their own
## table, so they stand still or step and never slide. Before and after it he is in his idle, breathing and shifting his weight.
## The right arm and the fan are steered by the timeline (`steer`, content/presentation/weapon_holds/madara.tres): see basic/build.py.
## Run after import:  tools/heavy.sh tools/godot.sh headless --script res://pipeline/madara/make_basic.gd
## then pipeline/madara/grip_fingers.gd (it closes his hand round the fan).

const MOVE := &"Madara_Basic_GunbaiStrike"
const SWORD := &"Shared_ual2_Sword_Heavy_Combo"
const IDLE := &"Madara_Idle_Stand"
const FIRST := -92.0
const LAST := 66.0
const RATE := 60.0

## The second of the sword clip at each frame. The draw creeps on until the strike lets go.
const SWING := [[-62, 0.2], [-42, 0.28], [-26, 0.33], [-12, 0.352], [-7, 0.374], [-3.5, 0.424], [0, 0.492], [4, 0.545], [10, 0.59], [22, 0.65], [44, 0.72], [66, 0.72]]
## From when to when he goes from the idle into the swing, and back: he straightens up after the blow.
const INTO := [-64.0, -34.0]
const BACK_HOME := [9.0, 26.0]
## Frames each part comes after the hips.
const BEHIND := {"Hips": 0.0, "Spine": 1.0, "Chest": 2.0, "UpperChest": 3.0, "Neck": 4.0, "Head": 4.0, "Shoulder": 4.0, "UpperArm": 5.0, "LowerArm": 6.5, "Hand": 8.0}

## The feet stand on the floor by this table, never by the borrowed swing. His spot does not move while he is seen, so a row
## that repeats its place is a foot that stands still.
## Hips over his spot: [frame, x to his left, how far they sink, z to the enemy].
const HIPS := [[-92, 0.0, 0.0, 0.0], [-58, 0.0, 0.0, 0.0], [-54, 0.0, 0.03, 0.03], [-42, 0.01, 0.08, 0.12], [-28, 0.03, 0.19, 0.24], [-18, 0.05, 0.23, 0.22], [-10, 0.05, 0.24, 0.2],
	[-4, 0.03, 0.2, 0.52], [0, 0.0, 0.21, 0.82], [6, -0.01, 0.23, 0.9], [16, 0.0, 0.2, 0.92], [30, 0.0, 0.15, 0.9], [50, 0.0, 0.13, 0.89], [54, 0.0, 0.0, 0.0], [66, 0.0, 0.0, 0.0]]
## Each foot: [frame, x, lift of the ankle, z, degrees outward, degrees the heel is up].
const LEFT_FOOT := [[-92, 0.354, 0.0, 0.049, 0, 0], [-48, 0.354, 0.0, 0.049, 0, 0], [-38, 0.3, 0.1, 0.36, 0, 12], [-28, 0.25, 0.0, 0.6, 0, 0], [50.2, 0.25, 0.0, 0.6, 0, 0], [52, 0.3, 0.02, 0.3, 0, 0], [54, 0.354, 0.0, 0.049, 0, 0], [66, 0.354, 0.0, 0.049, 0, 0]]
const RIGHT_FOOT := [[-92, -0.132, 0.0, -0.206, 0, 0], [-15, -0.132, 0.0, -0.206, 0, 0], [-10, -0.14, 0.07, 0.05, 0, 22], [-5, -0.15, 0.13, 0.7, 0, 8], [-1, -0.14, 0.0, 1.2, 0, 0],
	[50.2, -0.14, 0.0, 1.2, 0, 0], [52, -0.13, 0.02, 0.5, 0, 0], [54, -0.132, 0.0, -0.206, 0, 0], [66, -0.132, 0.0, -0.206, 0, 0]]

## What keeps him alive, in degrees: the back forward, the head forward, turned to his left, tipped to his right shoulder, and the
## chest wound up further than the swing has it.
const LEAN := [[-92, 0], [-58, 0], [-44, 5], [-30, 2], [-10, -3], [2, 9], [12, 10], [30, 3], [44, 0], [66, 0]]
const NOD := [[-92, 0], [-80, 1], [-64, -5], [-54, -2], [-40, 3], [-24, -4], [-9, -7], [3, 4], [16, 2], [26, -4], [50, -3], [54, 0], [66, 0]]
const TURN := [[-92, 0], [-80, 0], [-64, -4], [-52, 0], [-10, 6], [2, 0], [14, 0], [30, 10], [50, 13], [54, 0], [66, 0]]
const TILT := [[-92, 0], [-81, 0], [-64, 9], [-54, 4], [-30, 0], [14, 0], [27, 6], [50, 7], [54, 0], [66, 0]]
const WIND := [[-46, 0], [-26, -6], [-9, -14], [1, 8], [10, 14], [24, 5], [44, 0]]

## His idle holds the open left hand up in front of him. Beside the enemy and in the close look at his face it hangs down instead: 1 = down.
const LEFT_DOWN := [[-92, 0], [-59, 0], [-55, 1], [-42, 1], [-28, 0], [8, 0], [26, 1], [50, 1], [54, 0], [66, 0]]

var _idle: Animation
var _sword: Animation
var _tracks := {}  # animation -> bone -> rotation track
var _soles := {}  # foot -> points under it, from the ankle, in the rest pose
var _floor := {}  # foot -> how high its lowest point is in the idle
var _flat := {}  # foot -> how it is turned in the idle, flat on the floor


func _initialize() -> void:
	var model := (load(DIR + "madara_model.tscn") as PackedScene).instantiate()
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	var borrowed := load(DIR + "madara_imported.res") as AnimationLibrary
	var made := load(DIR + "madara_anims.res") as AnimationLibrary
	_idle = made.get_animation(IDLE)
	_sword = borrowed.get_animation(SWORD)
	for clip: Animation in [_idle, _sword]:
		_tracks[clip] = {}
		for i in clip.get_track_count():
			if clip.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				_tracks[clip][_skeleton.find_bone(clip.track_get_path(i).get_concatenated_subnames())] = i
	print("make_basic: motion scale ", _skeleton.motion_scale)
	_measure_feet()
	if made.has_animation(MOVE):
		made.remove_animation(MOVE)
	made.add_animation(MOVE, _build_strike())
	var saved := ResourceSaver.save(made, DIR + "madara_anims.res")
	print("make_basic: ", made.get_animation(MOVE).length, " s, saved ", saved == OK)
	model.free()
	quit(0 if saved == OK else 1)


func _build_strike() -> Animation:
	var out := Animation.new()
	out.length = (LAST - FIRST) / RATE
	var hips := _skeleton.find_bone("Hips")
	var place := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(place, NodePath("%GeneralSkeleton:Hips"))
	var turns := {}
	for bone: int in _tracks[_idle]:
		if bone >= 0:
			turns[bone] = out.add_track(Animation.TYPE_ROTATION_3D)
			out.track_set_path(turns[bone], NodePath("%GeneralSkeleton:" + _skeleton.get_bone_name(bone)))
	for key in int(LAST - FIRST) + 2:
		var at := minf(key / RATE, out.length)
		var frame := FIRST + at * RATE
		_skeleton.reset_bone_poses()
		for bone: int in turns:
			_skeleton.set_bone_pose_rotation(bone, _turned(bone, frame))
		_stand(frame)
		_live(frame)
		# The game shrinks the way of the hips by the skeleton's motion_scale; written that much longer, the feet stay where they stand.
		var idle_hips := _idle_hips(frame)
		out.position_track_insert_key(place, at, idle_hips + (_skeleton.get_bone_pose_position(hips) - idle_hips) / _skeleton.motion_scale)
		for bone: int in turns:
			out.rotation_track_insert_key(turns[bone], at, _skeleton.get_bone_pose_rotation(bone))
	return out


## A bone between the idle and the swing: the middle of a few moments round `frame`, so that no key of the sword clip shows.
func _turned(bone: int, frame: float) -> Quaternion:
	var late := frame - _behind(bone) * (1.0 - smoothstep(-14.0, -6.0, frame) * 0.75) * (1.0 - smoothstep(12.0, 20.0, frame))
	var wide := lerpf(2.4, 0.8, smoothstep(-16.0, -6.0, frame) * (1.0 - smoothstep(6.0, 14.0, frame) * (1.0 - smoothstep(16.0, 21.0, frame))))
	var out := _blended(bone, late)
	for step: Array in [[-1.0, 0.5], [1.0, 1.0 / 3.0], [-2.0, 0.1], [2.0, 0.09]]:
		out = out.slerp(_blended(bone, late + step[0] * wide), step[1])
	return out


func _blended(bone: int, frame: float) -> Quaternion:
	var stand := _idle.rotation_track_interpolate(_tracks[_idle][bone], fposmod((frame - FIRST) / RATE, _idle.length))
	var share := smoothstep(INTO[0], INTO[1], frame) * (1.0 - smoothstep(BACK_HOME[0], BACK_HOME[1], frame))
	if share <= 0.0 or not _tracks[_sword].has(bone):
		return stand
	return stand.slerp(_sword.rotation_track_interpolate(_tracks[_sword][bone], _row(SWING, frame)), share)


func _behind(bone: int) -> float:
	var word := String(_skeleton.get_bone_name(bone)).trim_prefix("Left").trim_prefix("Right")
	return BEHIND.get(word, 0.0)


# --- Hips and feet ---------------------------------------------------------------

func _stand(frame: float) -> void:
	var hips := _skeleton.find_bone("Hips")
	var idle_at := _idle_hips(frame)
	_skeleton.set_bone_pose_position(hips, idle_at + Vector3(_column(HIPS, 1, frame), -_column(HIPS, 2, frame), _column(HIPS, 3, frame)))
	for word: String in ["Left", "Right"]:
		var rows: Array = LEFT_FOOT if word == "Left" else RIGHT_FOOT
		var bones := [word + "UpperLeg", word + "LowerLeg", word + "Foot"].map(_skeleton.find_bone)
		var side := 1.0 if word == "Left" else -1.0
		var turn := Quaternion(Vector3.UP, deg_to_rad(side * _column(rows, 4, frame))) * Quaternion(Vector3.RIGHT, deg_to_rad(_column(rows, 5, frame))) * (_flat[word] as Quaternion)
		var toes := _skeleton.find_bone(word + "Toes")
		_skeleton.set_bone_pose_rotation(toes, _idle.rotation_track_interpolate(_tracks[_idle][toes], 0.0))
		var goal := Vector3(_column(rows, 1, frame), _floor[word] - _lowest(word, turn) + _column(rows, 2, frame), _column(rows, 3, frame))
		_step(bones, goal, turn)


func _idle_hips(frame: float) -> Vector3:
	return _idle.position_track_interpolate(_idle.find_track(NodePath("%GeneralSkeleton:Hips"), Animation.TYPE_POSITION_3D), fposmod((frame - FIRST) / RATE, _idle.length))


## Bends the leg so that the ankle is at `goal`, the knee the way it already points and ahead.
func _step(bones: Array, goal: Vector3, turn: Quaternion) -> void:
	var top := _at(bones[0]).origin
	var knee := _at(bones[1]).origin
	var a := top.distance_to(knee)
	var b := knee.distance_to(_at(bones[2]).origin)
	var way := (goal - top).limit_length((a + b) * 0.995)
	var line := way.normalized()
	var along := (way.length_squared() + a * a - b * b) / (2.0 * way.length())
	var out := (knee - top) * 0.5 + Vector3(0.0, 0.0, 0.3)
	out = (out - line * out.dot(line)).normalized()
	_aim(bones[0], bones[1], top + line * along + out * sqrt(maxf(a * a - along * along, 0.0)))
	_aim(bones[1], bones[2], top + way)
	_set_global(bones[2], turn)


## The points under each foot (heel, ball, tip of the toes) seen from the ankle, and the floor as the idle has it.
func _measure_feet() -> void:
	_skeleton.reset_bone_poses()
	for bone: int in _tracks[_idle]:
		if bone >= 0:
			_skeleton.set_bone_pose_rotation(bone, _idle.rotation_track_interpolate(_tracks[_idle][bone], 0.0))
	var hips := _idle.find_track(NodePath("%GeneralSkeleton:Hips"), Animation.TYPE_POSITION_3D)
	_skeleton.set_bone_pose_position(_skeleton.find_bone("Hips"), _idle.position_track_interpolate(hips, 0.0))
	for word: String in ["Left", "Right"]:
		var foot := _skeleton.find_bone(word + "Foot")
		var rest := _skeleton.get_bone_global_rest(foot)
		var toes := _skeleton.get_bone_global_rest(_skeleton.find_bone(word + "Toes")).origin
		_soles[word] = [Vector3(rest.origin.x, 0.0, rest.origin.z - 0.05), Vector3(toes.x, 0.0, toes.z), Vector3(toes.x, 0.0, toes.z + 0.07)].map(
				func(point: Vector3) -> Vector3: return rest.basis.orthonormalized().inverse() * (point - rest.origin))
		var pose := _at(foot)
		_flat[word] = pose.basis.get_rotation_quaternion()
		_floor[word] = pose.origin.y + _lowest(word, pose.basis.get_rotation_quaternion())
		print("make_basic: ", word, " foot, ankle ", pose.origin, ", floor ", _floor[word])


func _lowest(word: String, turn: Quaternion) -> float:
	return _soles[word].map(func(point: Vector3) -> float: return (turn * point).y).min()


# --- What keeps him alive --------------------------------------------------------

func _live(frame: float) -> void:
	var ends := smoothstep(FIRST, FIRST + 12.0, frame) * (1.0 - smoothstep(LAST - 12.0, LAST, frame))  # it joins the idle at both ends
	var breath := sin((frame - FIRST) / RATE * TAU * 0.55) * ends
	var sway := sin((frame - FIRST) / RATE * TAU * 0.4 + 0.6) * ends
	for part: Array in [["Spine", 0.3, 0.0], ["Chest", 0.4, 2.0], ["UpperChest", 0.3, 4.0]]:
		_turn(part[0], Vector3.RIGHT, _row(LEAN, frame - part[2]) * part[1] - 1.3 * breath)
		_turn(part[0], Vector3.UP, _row(WIND, frame - part[2]) * part[1] + 1.4 * sway)
	_turn("Spine", Vector3.BACK, 1.8 * sway)
	_turn("Head", Vector3.RIGHT, _row(NOD, frame - 3.0) + 1.2 * breath)
	_turn("Head", Vector3.UP, _row(TURN, frame) - 2.0 * sway)
	_turn("Head", Vector3.BACK, _row(TILT, frame))
	_hang_left(_row(LEFT_DOWN, frame))
	_turn("LeftShoulder", Vector3.BACK, 2.5 * breath)
	_turn("RightShoulder", Vector3.BACK, -2.5 * breath)


func _hang_left(share: float) -> void:
	if share <= 0.0:
		return
	var bones := ["LeftUpperArm", "LeftLowerArm", "LeftHand"].map(_skeleton.find_bone)
	var was := bones.map(_skeleton.get_bone_pose_rotation)
	for bone: int in bones:
		_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())
	_aim(bones[0], bones[1], _at(bones[0]).origin + Vector3(0.3, -1.0, -0.12))
	_aim(bones[1], bones[2], _at(bones[1]).origin + Vector3(0.12, -1.0, 0.25))
	for i in bones.size():
		_skeleton.set_bone_pose_rotation(bones[i], (was[i] as Quaternion).slerp(_skeleton.get_bone_pose_rotation(bones[i]), share))


static func _column(rows: Array, column: int, frame: float) -> float:
	return _row(rows.map(func(row: Array) -> Array: return [row[0], row[column]]), frame)
