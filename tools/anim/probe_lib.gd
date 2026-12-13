extends SceneTree
## Prints, for every clip of a library, the range of the hips position (metres): tools/godot.sh headless --script res://tools/anim/probe_lib.gd -- --lib=res://x.res
func _init() -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lib="): path = a.substr(6)
	var lib := load(path) as AnimationLibrary
	for n in lib.get_animation_list():
		var an := lib.get_animation(n)
		for i in an.get_track_count():
			if an.track_get_type(i) == Animation.TYPE_POSITION_3D and String(an.track_get_path(i)).ends_with("Hips"):
				var lo := Vector3(1e9, 1e9, 1e9)
				var hi := -lo
				for k in an.track_get_key_count(i):
					var p: Vector3 = an.track_get_key_value(i, k)
					lo = lo.min(p)
					hi = hi.max(p)
				print("HIPS %s lo=%s hi=%s" % [n, lo.snappedf(0.01), hi.snappedf(0.01)])
	quit(0)
