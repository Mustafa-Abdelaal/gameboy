extends SceneTree
## Counts rotation keys that sit on the straight line between their neighbours (a sign the clip was
## resampled from a lower frame rate). Usage:
##   tools/godot.sh headless --script res://tools/anim/key_line_check.gd -- --lib=res://x.res --clip=Name
## Prints per clip: inner keys, keys on the line, percentage, keys per second, and the same
## for fast keys only and moving tracks only (static tracks are always on the line and hide the effect).
## The fast-key percentage is the one to read: about 50% means the clip was baked at half its rate.

const TOLERANCE_DEG := 0.3  # a tool setting, not gameplay; override with --tol=<degrees>
const MOVING_DEG := 3.0
## A key is "fast" when its two neighbours are more than this far apart. On fast keys the 30-in-60
## bake bug shows clearly: about half of them sit exactly on the line. Slow motion is near the line anyway.
const FAST_DEG := 2.0


func _initialize() -> void:
	var lib_path := ""
	var clip := ""
	var tol := TOLERANCE_DEG
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lib="):
			lib_path = a.substr(6)
		elif a.begins_with("--tol="):
			tol = float(a.substr(6))
		elif a.begins_with("--clip="):
			clip = a.substr(7)
	var lib := load(lib_path) as AnimationLibrary
	if lib == null or not lib.has_animation(clip):
		printerr("key_line_check: cannot find clip '%s' in %s" % [clip, lib_path])
		quit(1)
		return
	var anim := lib.get_animation(clip)
	var total := 0
	var online := 0
	var max_keys := 0
	var mov_total := 0  # same count, but only for tracks that really move (more than MOVING_DEG)
	var mov_online := 0
	var fast_total := 0
	var fast_online := 0
	for t in anim.get_track_count():
		if anim.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var n := anim.track_get_key_count(t)
		max_keys = maxi(max_keys, n)
		var t_total := 0
		var t_online := 0
		var first: Quaternion = anim.track_get_key_value(t, 0)
		var moving := false
		for k in range(1, n):
			var qk: Quaternion = anim.track_get_key_value(t, k)
			if rad_to_deg(first.angle_to(qk if first.dot(qk) >= 0.0 else -qk)) > MOVING_DEG:
				moving = true
				break
		for k in range(1, n - 1):
			var t0 := anim.track_get_key_time(t, k - 1)
			var t1 := anim.track_get_key_time(t, k)
			var t2 := anim.track_get_key_time(t, k + 1)
			var q0: Quaternion = anim.track_get_key_value(t, k - 1)
			var q1: Quaternion = anim.track_get_key_value(t, k)
			var q2: Quaternion = anim.track_get_key_value(t, k + 1)
			var w := (t1 - t0) / maxf(t2 - t0, 0.000001)
			var mid := q0.slerp(q2, w)
			var ang := rad_to_deg(mid.angle_to(q1)) if mid.dot(q1) >= 0.0 else rad_to_deg(mid.angle_to(-q1))
			t_total += 1
			if ang <= tol:
				t_online += 1
			if rad_to_deg(q0.angle_to(q2 if q0.dot(q2) >= 0.0 else -q2)) > FAST_DEG:
				fast_total += 1
				if ang <= tol:
					fast_online += 1
		total += t_total
		online += t_online
		if moving:
			mov_total += t_total
			mov_online += t_online
	var pct := 100.0 * online / maxf(total, 1)
	print("CLIP %s: length %.3f s, inner keys %d, on the line %d (%.1f%%), keys per second %.1f" % [clip, anim.length, total, online, pct, max_keys / maxf(anim.length, 0.001)])
	print("  fast keys only (neighbours over %.0f degrees apart): %d, on the line %d (%.1f%%)" % [FAST_DEG, fast_total, fast_online, 100.0 * fast_online / maxf(fast_total, 1)])
	print("  moving tracks only: inner keys %d, on the line %d (%.1f%%)" % [mov_total, mov_online, 100.0 * mov_online / maxf(mov_total, 1)])
	quit(0)
