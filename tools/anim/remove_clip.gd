extends SceneTree
## Removes clips from an AnimationLibrary file.
## Usage: godot --headless --script res://tools/anim/remove_clip.gd -- --lib=res://x_imported.res --clips=Ani_A,Ani_B
func _init() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var lib := load(a["lib"]) as AnimationLibrary
	for c in String(a["clips"]).split(","):
		if lib.has_animation(c):
			lib.remove_animation(c)
			print("removed ", c)
	ResourceSaver.save(lib, a["lib"])
	quit(0)
