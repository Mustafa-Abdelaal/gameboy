extends SceneTree
## Dev tool: writes one clip of a character as a .glb (model + skeleton + that animation), the same
## kind of file you would download from a free pack. Used to test tools/anim/import_clip.sh.
## Usage: tools/godot.sh headless --script res://tools/anim/export_clip.gd -- \
##          --model=res://x.tscn --lib=res://lib.res --clip=Slash --out=<file.glb>
##        or --jobs=res://jobs.json, a list of {"model", "lib", "clip", "out"}: many clips in one start

const PoseLib := preload("res://tools/anim/pose_lib.gd")


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			args[p[0]] = p[1]
	var jobs: Variant = [args]
	if args.has("jobs"):
		jobs = JSON.parse_string(FileAccess.get_file_as_string(args["jobs"]))
	var failed := not (jobs is Array)
	for job in (jobs if jobs is Array else []):
		failed = not _export(job) or failed
	quit(1 if failed else 0)


func _export(args: Dictionary) -> bool:
	if not (args.has("model") and args.has("lib") and args.has("clip") and args.has("out")):
		printerr("usage: --model=res://x.tscn --lib=res://lib.res --clip=Slash --out=file.glb")
		return false
	var model := (load(args["model"]) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	var skel := PoseLib.find_skeleton(model)
	var lib := load(args["lib"]) as AnimationLibrary
	if skel == null or lib == null or not lib.has_animation(args["clip"]):
		printerr("export_clip: need a model with a skeleton and a library that has the clip")
		return false
	for n in model.find_children("*", "AnimationPlayer", true, false):
		n.get_parent().remove_child(n)
		n.free()
	var anim := lib.get_animation(args["clip"])
	var proot := PoseLib.player_root_for(model, skel, anim)
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	proot.add_child(ap)
	ap.owner = model
	var l2 := AnimationLibrary.new()
	l2.add_animation(args["clip"], anim)
	ap.add_animation_library("", l2)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(model, state)
	if err == OK:
		err = doc.write_to_filesystem(state, args["out"])
	print("export_clip: ", args["out"], " err=", err)
	root.remove_child(model)
	model.free()
	return err == OK
