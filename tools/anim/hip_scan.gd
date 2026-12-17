extends SceneTree
## Prints hips position every 0.2 s and yaw jumps over 40 degrees per clip of a library. Finds dashes that leave the spot and baked camera cuts.
## `tools/godot.sh headless --script res://tools/anim/hip_scan.gd -- --lib=res://assets/characters/<id>/<id>_imported.res` (default: Archer's).
func _init() -> void:
	var path := "res://assets/characters/archer/archer_imported.res"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lib="):
			path = a.trim_prefix("--lib=")
	var lib := load(path) as AnimationLibrary
	for n in lib.get_animation_list():
		var an := lib.get_animation(n)
		for i in an.get_track_count():
			var p := String(an.track_get_path(i))
			if p.ends_with("Hips") and an.track_get_type(i) == Animation.TYPE_POSITION_3D:
				var s := ""
				for t in range(0, int(an.length * 10) + 1, 2):
					var v: Vector3 = an.position_track_interpolate(i, t / 10.0)
					s += "%.1f:(%.2f,%.2f,%.2f) " % [t / 10.0, v.x, v.y, v.z]
				print("POS ", n, " ", s)
			if p.ends_with("Hips") and an.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				var s := ""
				var prev := 0.0
				for t in range(0, int(an.length * 30) + 1):
					var q: Quaternion = an.rotation_track_interpolate(i, t / 30.0)
					var yaw := rad_to_deg(q.get_euler().y)
					if t > 0 and absf(angle_difference(deg_to_rad(prev), deg_to_rad(yaw))) > deg_to_rad(40):
						s += "JUMP@%.2fs(%.0f->%.0f) " % [t / 30.0, prev, yaw]
					prev = yaw
				print("YAW ", n, " ", s)
	quit(0)
