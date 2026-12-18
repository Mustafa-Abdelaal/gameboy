extends SceneTree
## Lists every clip of an animation library as one line: its name, length (seconds), track count and loop mode.
## `tools/godot.sh headless --script res://tools/pipeline/lib_dump.gd -- --lib=res://assets/characters/<id>/<id>_imported.res`
## Prints `LIBDUMP_JSON [{"clip": "Ani_Die", "length": 2.0, "tracks": 195, "loop": 0}, ...]` (read by tools/pipeline/compare_library.py).
func _init() -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lib="):
			path = a.trim_prefix("--lib=")
	var lib := load(path) as AnimationLibrary
	if lib == null:
		printerr("lib_dump: cannot load the library '", path, "'")
		quit(2)
		return
	var rows: Array = []
	for n in lib.get_animation_list():
		var an := lib.get_animation(n)
		rows.append({"clip": String(n), "length": snappedf(an.length, 0.0001), "tracks": an.get_track_count(), "loop": int(an.loop_mode)})
	print("LIBDUMP_JSON ", JSON.stringify(rows))
	quit(0)
