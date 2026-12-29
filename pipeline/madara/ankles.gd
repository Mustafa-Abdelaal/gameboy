extends SceneTree
## Prints where Madara's hips, ankles and toes stand in a clip of his (default his idle): start values for a foot table.
##   tools/heavy.sh tools/godot.sh headless --script res://pipeline/madara/ankles.gd -- [clip] [step seconds]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var clip := args[0] if args.size() > 0 else "Madara_Idle_Stand"
	var step := float(args[1]) if args.size() > 1 else 1.0  # tune-ok
	var model := (load("res://assets/characters/madara/madara_model.tscn") as PackedScene).instantiate()
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var anim := (load("res://assets/characters/madara/madara_anims.res") as AnimationLibrary).get_animation(clip)
	var at := 0.0
	print("ankles: ", clip, " ", anim.length, " s, model scale ", model.scale)
	while at <= anim.length:
		for i in anim.get_track_count():
			var bone := sk.find_bone(anim.track_get_path(i).get_concatenated_subnames())
			if bone < 0:
				continue
			if anim.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				sk.set_bone_pose_rotation(bone, anim.rotation_track_interpolate(i, at))
			elif anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
				sk.set_bone_pose_position(bone, anim.position_track_interpolate(i, at))
		var line := "%.3f" % at
		for word: String in ["Hips", "LeftFoot", "LeftToes", "RightFoot", "RightToes", "Head", "LeftHand", "RightHand"]:
			line += "  %s %.3v" % [word, _at(sk, sk.find_bone(word)).origin]
		print(line)
		at += step
	model.free()
	quit()


func _at(sk: Skeleton3D, bone: int) -> Transform3D:
	var at := Transform3D.IDENTITY
	while bone >= 0:
		at = sk.get_bone_pose(bone) * at
		bone = sk.get_bone_parent(bone)
	return at
