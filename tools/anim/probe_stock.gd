extends SceneTree
## Prints one JSON line per animation file: length in seconds and how far the hips travel sideways
## (as a share of the hips' height, so units do not matter). Read-only; used to fill
## content/animation_catalog/stock_clips.json. Usage:
##   tools/godot.sh headless --script res://tools/anim/probe_stock.gd -- --files=res://a.fbx,res://b.fbx --out=res://x.json

func _init() -> void:
	var files := ""
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--files="): files = a.substr(8)
		if a.begins_with("--out="): out = a.substr(6)
	var res := {}
	for f in files.split(","):
		var doc: GLTFDocument = ClassDB.instantiate("FBXDocument")
		var st: GLTFState = ClassDB.instantiate("FBXState")
		if doc.append_from_file(f, st, 0, f.get_base_dir()) != OK:
			res[f] = {"error": "read"}
			continue
		var n := doc.generate_scene(st)
		var ap: AnimationPlayer = null
		for c in n.find_children("*", "AnimationPlayer", true, false):
			ap = c
		if ap == null:
			res[f] = {"error": "no anim"}
			continue
		var best: Animation = null
		for an in ap.get_animation_list():
			var a := ap.get_animation(an)
			if String(an) != "RESET" and (best == null or a.length > best.length):
				best = a
		var info := {"length": snappedf(best.length, 0.01), "travel": 0.0, "tracks": best.get_track_count()}
		for i in best.get_track_count():
			if best.track_get_type(i) == Animation.TYPE_POSITION_3D and String(best.track_get_path(i)).to_lower().ends_with("hips"):
				var p0: Vector3 = best.track_get_key_value(i, 0)
				var mx := 0.0
				var my_min := p0.y
				for k in best.track_get_key_count(i):
					var p: Vector3 = best.track_get_key_value(i, k)
					mx = maxf(mx, Vector2(p.x - p0.x, p.z - p0.z).length())
					my_min = minf(my_min, p.y)
				info["travel"] = snappedf(mx / maxf(p0.y, 0.001), 0.01)
				info["hips_low"] = snappedf(my_min / maxf(p0.y, 0.001), 0.01)
		res[f] = info
		n.free()
	var fh := FileAccess.open(out, FileAccess.WRITE)
	fh.store_string(JSON.stringify(res, "  "))
	quit(0)
