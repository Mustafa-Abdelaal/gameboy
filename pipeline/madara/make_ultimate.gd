extends "res://pipeline/madara/make_light.gd"
## Builds Madara_Ultimate_TengaiShinsei into madara_anims.res: a short sign at his mouth, then his arms fold and stay folded
## to the end (docs/handoffs/2026-12-28-owner-review/README.md, "Madara's ultimate"). He is calm: no lean, no raised hand.
## The arm, hand and finger maths is make_light.gd's. Animation, not gameplay. Run after import and after grip_fingers.gd:
##   tools/godot.sh headless --script res://pipeline/madara/make_ultimate.gd

const NAME := &"Madara_Ultimate_TengaiShinsei"
const SECONDS := 16.0  # longer than the scene, so it never ends in the picture
const SIGN_THERE := 0.28  # the sign is closed
const SIGN_OVER := 0.80  # the hands leave it
const FOLDED := 1.42
## His left hand stands upright before his mouth, two fingers straight; the right forearm lies across the chest under it.
const LEFT := {"by": "mouth", "tip": Vector3(0.0, 0.055, 0.085), "fingers": Vector3(-0.10, 1.0, -0.04), "palm": Vector3(-1.0, -0.1, 0.0), "curl": [0.55, 0.0, 0.0, 0.95, 0.95]}
const RIGHT := {"by": "chest", "at": Vector3(0.02, -0.13, 0.20), "fingers": Vector3(-1.0, 0.12, 0.10), "palm": Vector3(0.0, -0.35, -1.0), "curl": [0.3, 0.12, 0.12, 0.15, 0.2]}
const FOLD_CURL := {"Left": [0.2, 0.25, 0.3, 0.35, 0.4], "Right": [0.2, 0.25, 0.3, 0.35, 0.4]}
const TRUNK := ["Spine", "Chest", "UpperChest", "Neck", "Head"]
const ARMS := ["Shoulder", "UpperArm", "LowerArm", "Hand"]

var _folded: Animation


func _initialize() -> void:
	var model := (load(DIR + "madara_model.tscn") as PackedScene).instantiate()
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_pose = PoseLib.new()
	var wrong: String = _pose.setup(_skeleton, "")
	if wrong != "":
		printerr("make_ultimate: ", wrong)
		quit(1)
		return
	_size = _skeleton.get_bone_global_rest(_skeleton.find_bone("Head")).origin.y / 1.6
	var imported := load(DIR + "madara_imported.res") as AnimationLibrary
	var made := load(DIR + "madara_anims.res") as AnimationLibrary
	_folded = imported.get_animation(&"Shared_ual2_Idle_FoldArms")
	if made.has_animation(NAME):
		made.remove_animation(NAME)
	made.add_animation(NAME, _clip(imported.get_animation(&"Shared_mydei_idle")))
	var saved := ResourceSaver.save(made, DIR + "madara_anims.res")
	print("make_ultimate: ", made.get_animation(NAME).length, " s, saved ", saved == OK)
	model.free()
	quit(0 if saved == OK else 1)


func _clip(idle: Animation) -> Animation:
	var anim := Animation.new()
	anim.length = SECONDS
	var tracks := {}  # bone -> [track of the clip, track of the idle or -1]
	var places := {}
	var base := ""
	for i in idle.get_track_count():
		var type := idle.track_get_type(i)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D:
			continue
		var track := anim.add_track(type)
		anim.track_set_path(track, idle.track_get_path(i))
		base = String(idle.track_get_path(i).get_concatenated_names())
		(tracks if type == Animation.TYPE_ROTATION_3D else places)[_skeleton.find_bone(idle.track_get_path(i).get_subname(0))] = [track, i]
	for bone in _finger_bones():
		if not tracks.has(bone):
			var track := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(track, NodePath("%s:%s" % [base, _skeleton.get_bone_name(bone)]))
			tracks[bone] = [track, -1]
	for frame in int(SECONDS * FPS) + 1:
		var at := frame / FPS
		_skeleton.reset_bone_poses()
		for bone: int in places:
			_skeleton.set_bone_pose_position(bone, idle.position_track_interpolate(places[bone][1], fmod(at * 0.6, idle.length)))
		for bone: int in tracks:
			if tracks[bone][1] >= 0:
				_skeleton.set_bone_pose_rotation(bone, idle.rotation_track_interpolate(tracks[bone][1], fmod(at * 0.6, idle.length)))
		_stand(at)
		for bone: int in places:
			anim.position_track_insert_key(places[bone][0], at, _skeleton.get_bone_pose_position(bone))
		for bone: int in tracks:
			anim.rotation_track_insert_key(tracks[bone][0], at, _skeleton.get_bone_pose_rotation(bone))
	return anim


func _stand(at: float) -> void:
	var fold := smoothstep(SIGN_OVER, FOLDED, at)
	var breath := sin(at * TAU * 0.3)
	var late := sin(at * TAU * 0.3 - 0.7)
	# the trunk stands straight from the start: the idle he comes from leans and holds a hand up
	for part: String in TRUNK:
		_from_fold(part, at, 1.0)
	_turn("Chest", Vector3.RIGHT, -1.6 * breath)
	_turn("UpperChest", Vector3.RIGHT, -1.0 * breath)
	var close := smoothstep(0.0, SIGN_THERE, at) * (1.0 - fold)
	_turn("Neck", Vector3.RIGHT, 3.0 * close + 1.0 * late)
	_turn("Head", Vector3.RIGHT, 3.0 + 4.0 * close + 1.2 * late)  # the chin a little down: he looks at them from above
	_turn("Head", Vector3.UP, 1.6 * sin(at * TAU * 0.11))
	_turn("Head", Vector3.BACK, 1.2 * sin(at * TAU * 0.13 + 1.0))
	for side: float in [1.0, -1.0]:
		_arm(side, at, fold, breath)


## Turns a bone to where the folded clip has it.
func _from_fold(bone_name: String, at: float, weight: float) -> void:
	var bone := _skeleton.find_bone(bone_name)
	for i in _folded.get_track_count():
		if bone >= 0 and _folded.track_get_type(i) == Animation.TYPE_ROTATION_3D and String(_folded.track_get_path(i).get_subname(0)) == bone_name:
			var pose := _folded.rotation_track_interpolate(i, fmod(at, _folded.length))
			_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_pose_rotation(bone).slerp(pose, weight))


func _arm(side: float, at: float, fold: float, breath: float) -> void:
	var word := "Left" if side > 0.0 else "Right"
	var bones := [word + "UpperArm", word + "LowerArm", word + "Hand"].map(_skeleton.find_bone)
	# the arm across the chest folds first, the other sinks onto it
	var mine := smoothstep(SIGN_OVER + (0.10 if side > 0.0 else 0.0), FOLDED + (0.08 if side > 0.0 else -0.04), at)
	var row: Dictionary = LEFT if side > 0.0 else RIGHT
	var there := _place(row, side)
	var from_below := 1.0 - smoothstep(-0.10, SIGN_THERE, at)  # at the cut the hands are already on their way up
	there.at += Vector3(0.05 * side, -0.20, 0.03) * from_below * _size + Vector3(0.0, 0.004 * breath, 0.0)
	_reach(bones, there.at, there.turn, side)
	for part: String in ARMS:
		_from_fold(word + part, at, mine)
	for f in FINGERS.size():
		for bone in _segments(word, FINGERS[f]):
			_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
					* _pose._finger_curl(bone, _skeleton.get_bone_name(bone), lerpf(row.curl[f], FOLD_CURL[word][f], mine), side > 0.0))
