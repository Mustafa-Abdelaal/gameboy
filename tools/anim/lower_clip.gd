extends SceneTree
## Lowers the hips of one clip by a constant (clips authored on a raised prop, e.g. a throne).
## Usage: godot --headless --script res://tools/anim/lower_clip.gd -- --lib=res://x_imported.res --clip=Ani_Skill03 --drop=1.4
func _init() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var path: String = a["lib"]
	var lib := load(path) as AnimationLibrary
	var an := lib.get_animation(a["clip"])
	var drop := float(a["drop"])
	for i in an.get_track_count():
		if String(an.track_get_path(i)).ends_with("Hips") and an.track_get_type(i) == Animation.TYPE_POSITION_3D:
			for k in an.track_get_key_count(i):
				var v: Vector3 = an.track_get_key_value(i, k)
				v.y -= drop
				an.track_set_key_value(i, k, v)
			print("lowered ", an.track_get_key_count(i), " keys by ", drop)
	ResourceSaver.save(lib, path)
	quit(0)
