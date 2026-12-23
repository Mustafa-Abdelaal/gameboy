extends SceneTree
# Per clip: frames where a body bone turns more than 12 deg, or the head or hips moves more than 3 cm, in one 60 fps frame.
func _init(): call_deferred("_run")
func _run():
	var c: String = OS.get_cmdline_user_args()[0]
	var m = load("res://assets/characters/%s/%s_model.tscn" % [c, c]).instantiate(); root.add_child(m)
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var bones := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"]
	var only: Array = OS.get_cmdline_user_args().slice(1)
	for an in ap.get_animation_library("imported").get_animation_list():
		if only.size() > 0 and not only.has(an): continue
		ap.play("imported/" + an); ap.seek(0, true)
		var n := int(ap.current_animation_length * 60)
		var prev := {}; var worst := []; var maxmv := 0.0; var maxturn := 0.0
		for f in n:
			ap.advance(1.0 / 60.0)
			await process_frame
			for b in bones:
				var bi := sk.find_bone(b)
				if bi < 0: continue
				var t: Transform3D = sk.get_bone_global_pose(bi)
				var q := t.basis.get_rotation_quaternion()
				if prev.has(b):
					var a := rad_to_deg(q.angle_to(prev[b][0])); maxturn = maxf(maxturn, a)
					var mv: float = t.origin.distance_to(prev[b][1]) * 100.0
					if b == "Head": maxmv = maxf(maxmv, mv)
					if a > 12.0: worst.append("%s f%d turn %.0f" % [b, f, a])
					if mv > 3.0 and (b == "Head"): worst.append("%s f%d move %.1fcm" % [b, f, mv])
				prev[b] = [q, t.origin]
		print("%s %s: max body turn %.1f deg/frame, max head move %.1f cm/frame; %s" % [c, an, maxturn, maxmv, ", ".join(worst.slice(0, 10))])
	quit()
