extends SceneTree
## Prints hips position every 0.2 s and yaw jumps over 40 degrees per clip of a library. Finds dashes that leave the spot and baked camera cuts.
## `tools/godot.sh headless --script res://tools/anim/hip_scan.gd -- --lib=res://assets/characters/<id>/<id>_imported.res` (default: Archer's).
## With `--json` it prints one line per clip, `HIPSCAN_JSON {...}`, for tools/pipeline/propose_clip_options.py:
## the clip's name and length, the hips position (x, y, z in metres) every hip_sample_seconds, the hips yaw (whole degrees)
## yaw_fps times a second, and the key count. The two sample rates are in content/clip_marks/hsr_guess_limits.tres.
const LIMITS_PATH := "res://content/clip_marks/hsr_guess_limits.tres"


func _init() -> void:
	var path := "res://assets/characters/archer/archer_imported.res"
	var as_json := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lib="):
			path = a.trim_prefix("--lib=")
		elif a == "--json":
			as_json = true
	var lib := load(path) as AnimationLibrary
	if lib == null:
		printerr("hip_scan: cannot load the library ", path)
		quit(2)
		return
	if as_json:
		_print_json(lib)
		quit(0)
		return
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


func _print_json(lib: AnimationLibrary) -> void:
	var lim := load(LIMITS_PATH) as HsrGuessLimits
	if lim == null:
		printerr("hip_scan: cannot load ", LIMITS_PATH)
		return
	for n in lib.get_animation_list():
		var an := lib.get_animation(n)
		var rec := {"clip": String(n), "length": snappedf(an.length, 0.0001), "tracks": an.get_track_count(), "pos_step": lim.hip_sample_seconds,
				"yaw_fps": lim.yaw_fps, "pos": [], "yaw": []}
		for i in an.get_track_count():
			var p := String(an.track_get_path(i))
			if not p.ends_with("Hips"):
				continue
			if an.track_get_type(i) == Animation.TYPE_POSITION_3D:
				var steps := int(an.length / lim.hip_sample_seconds)
				for k in range(0, steps + 1):
					var v: Vector3 = an.position_track_interpolate(i, minf(k * lim.hip_sample_seconds, an.length))
					rec["pos"].append([snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)])
				var vend: Vector3 = an.position_track_interpolate(i, an.length)  # the very last key, whatever the step
				rec["pos_end"] = [snappedf(vend.x, 0.001), snappedf(vend.y, 0.001), snappedf(vend.z, 0.001)]
			elif an.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				var frames := int(an.length * lim.yaw_fps)
				for t in range(0, frames + 1):
					var q: Quaternion = an.rotation_track_interpolate(i, float(t) / lim.yaw_fps)
					rec["yaw"].append(int(round(rad_to_deg(q.get_euler().y))))
		print("HIPSCAN_JSON ", JSON.stringify(rec))
