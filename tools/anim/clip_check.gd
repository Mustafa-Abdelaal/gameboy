extends SceneTree
## Checks a hero's finished clips (clip_runner.gd) with one load of the hero. Run it through tools/anim/clip_check.py.
## --id=a,b,c checks several heroes in one Godot start (each line then says which "hero").
##   --script res://tools/anim/clip_check.gd -- --id=<hero> [--clips=lib/Name,...] [--lib=res://x.res]
## --lib: check the clips of that library file (with --clips as plain names) instead of the model's own libraries.
## Prints one line "CC_CLIP {...}" per clip, then "CC_DONE <clips>".

const ClipRunner := preload("res://tools/anim/clip_runner.gd")


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		args[p[0]] = p[1] if p.size() > 1 else ""
	var total := 0
	for cid: String in String(args.get("id", "")).split(","):
		var n := _check(cid, args)
		if n < 0:
			quit(2)
			return
		total += n
	print("CC_DONE ", total)
	quit(0)


## One hero: its clips' CC_CLIP lines. Returns how many clips, -1 when it could not be checked.
func _check(cid: String, args: Dictionary) -> int:
	var path := ""
	for p in ["res://assets/characters/%s/%s_model.tscn" % [cid, cid], "res://assets/characters/%s_model.tscn" % cid]:
		if ResourceLoader.exists(p):
			path = p
			break
	var model: Node = (load(path) as PackedScene).instantiate() if path != "" else null
	var runner := ClipRunner.new()
	var err := "no model scene for '%s'" % cid if model == null else runner.load_model(model)
	if err != "":
		printerr("clip_check: ", err)
		return -1
	var libs := {}     # library name -> AnimationLibrary
	if args.has("lib"):
		libs[""] = load(String(args["lib"]))
	else:
		for ap: AnimationPlayer in model.find_children("*", "AnimationPlayer", true, false):
			for ln in ap.get_animation_library_list():
				if ln != &"":                                   # "" holds only RESET
					libs[String(ln)] = ap.get_animation_library(ln)
	var clips: Array = []
	var wanted := String(args.get("clips", "")).split(",", false)
	for ln: String in libs:
		for c in (libs[ln] as AnimationLibrary).get_animation_list():
			var full := String(c) if ln == "" else "%s/%s" % [ln, c]
			if wanted.is_empty() or full in wanted:
				clips.append([full, (libs[ln] as AnimationLibrary).get_animation(c)])
	for pair: Array in clips:
		print("CC_CLIP ", JSON.stringify({"hero": cid, "clip": pair[0], "length": snappedf((pair[1] as Animation).length, 0.01),
			"faults": runner.check_clip(pair[1], pair[0])}))
	model.free()
	return clips.size()
