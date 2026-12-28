extends SceneTree
## Makes a small looping waiting pose out of ONE moment of a clip a model already has: the clip rocks a few
## milliseconds back and forth around that moment (that is the breathing), and the feet can be set wider apart.
## Pick a moment in which the feet stand still. The clip goes into the given library; its other clips stay.
## Usage (headless; the last run for Shirou is the example):
##   tools/godot.sh headless --script res://tools/anim/make_waiting_pose.gd -- \
##     --model=res://content/skins/shirou_default.tres --lib=res://assets/characters/shirou/shirou_anims.res \
##     --from=imported/Shared_ual2_Sword_Block --name=Shirou_Idle_Traced --at=0.82 --rock=0.008 --seconds=3.4 --spread=5
## --at      the moment in the clip, seconds      --rock  how far it goes back and forth, seconds
## --seconds one breath                           --spread  degrees each leg is turned outward

const KEYS := 24
const LEGS := {"LeftUpperLeg": 1.0, "RightUpperLeg": -1.0}
const FEET := {"LeftUpperLeg": "LeftFoot", "RightUpperLeg": "RightFoot"}


func _initialize() -> void:
	await process_frame
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1]
	var model: Node3D = (load(args["model"]) as SkinData).model_scene.instantiate()
	root.add_child(model)
	await process_frame
	var bones: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	var source := player.get_animation(args["from"])
	var seconds := float(args["seconds"])
	var made := Animation.new()
	made.length = seconds
	made.loop_mode = Animation.LOOP_LINEAR
	for t in source.get_track_count():
		made.add_track(source.track_get_type(t))
		made.track_set_path(t, source.track_get_path(t))
	player.play(args["from"])
	for key in KEYS + 1:
		var turn := TAU * key / KEYS
		player.seek(float(args["at"]) + float(args["rock"]) * sin(turn), true)
		_spread(bones, deg_to_rad(float(args["spread"])))
		for t in source.get_track_count():
			var bone := bones.find_bone(source.track_get_path(t).get_concatenated_subnames())
			var at := seconds * key / KEYS
			if source.track_get_type(t) == Animation.TYPE_POSITION_3D:
				made.position_track_insert_key(t, at, bones.get_bone_pose_position(bone) / bones.motion_scale)
			elif source.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				made.rotation_track_insert_key(t, at, bones.get_bone_pose_rotation(bone))
	var library: AnimationLibrary = load(args["lib"])
	if library.has_animation(args["name"]):
		library.remove_animation(args["name"])
	library.add_animation(args["name"], made)
	var error := ResourceSaver.save(library, args["lib"])
	print("make_waiting_pose: %s, %d clips in the library, feet %.2f m apart" % [error_string(error),
			library.get_animation_list().size(), _apart(bones)])
	quit(0 if error == OK else 1)


## Turns both legs outward from the hip, keeps the soles flat, and lowers the hips so the feet stay on the floor.
func _spread(bones: Skeleton3D, angle: float) -> void:
	var before := _foot_height(bones)
	for leg: String in LEGS:
		var thigh := bones.find_bone(leg)
		var foot := bones.find_bone(FEET[leg])
		var sole := bones.get_bone_global_pose(foot).basis
		var pose := bones.get_bone_global_pose(thigh)
		pose.basis = Basis(Vector3.BACK, angle * float(LEGS[leg])) * pose.basis
		bones.set_bone_global_pose(thigh, pose)
		var foot_pose := bones.get_bone_global_pose(foot)
		foot_pose.basis = sole
		bones.set_bone_global_pose(foot, foot_pose)
	var hips := bones.find_bone("Hips")
	bones.set_bone_pose_position(hips, bones.get_bone_pose_position(hips) + Vector3.UP * (before - _foot_height(bones)))


func _foot_height(bones: Skeleton3D) -> float:
	return minf(bones.get_bone_global_pose(bones.find_bone("LeftFoot")).origin.y,
			bones.get_bone_global_pose(bones.find_bone("RightFoot")).origin.y)


func _apart(bones: Skeleton3D) -> float:
	var way := bones.get_bone_global_pose(bones.find_bone("LeftFoot")).origin - bones.get_bone_global_pose(bones.find_bone("RightFoot")).origin
	return Vector2(way.x, way.z).length()
