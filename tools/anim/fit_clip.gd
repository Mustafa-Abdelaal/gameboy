extends SceneTree
## Copies clips a model already has and moves the arms out of the body where they sink into it (body_clearance.gd).
## For a second model that borrows another model's clips: a hand that rested on the old hip can sit inside the new one.
## The borrowed clips stay as they are; the copies go to assets/characters/<id>/<id>_fitted.res, library name "fitted".
##   tools/godot.sh headless --script res://tools/anim/fit_clip.gd -- --character=kianahi --clips=custom/Kiana_Idle
## Add the library to the model scene once and name the copy in the skin (anim_idle = &"fitted/Kiana_Idle").
## Only the arms change.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const BodyClearance := preload("res://tools/anim/body_clearance.gd")
const BodyExempt := preload("res://tools/anim/body_exempt.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	var id := str(args.get("character", ""))
	var model := (load("res://assets/characters/%s/%s_model.tscn" % [id, id]) as PackedScene).instantiate()
	root.add_child(model)
	var rig := PoseLib.new()
	var problem := rig.setup(PoseLib.find_skeleton(model))
	var clearance := BodyClearance.new()
	clearance.exempt = BodyExempt.patterns(id)
	if problem == "":
		problem = clearance.setup(model, rig)
	if problem != "":
		push_error("fit_clip: " + problem)
		quit(1)
		return
	print(clearance.describe())
	var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var file := "res://assets/characters/%s/%s_fitted.res" % [id, id]
	var library := load(file) as AnimationLibrary if ResourceLoader.exists(file) else AnimationLibrary.new()
	var copied := 0
	for clip in str(args.get("clips", "")).split(",", false):
		if not player.has_animation(clip):
			push_error("fit_clip: %s has no clip %s" % [id, clip])
			quit(1)
			return
		var copy := player.get_animation(clip).duplicate(true) as Animation
		print(clearance.fix_note(clip, copy))
		var name := clip.get_file()
		if library.has_animation(name):
			library.remove_animation(name)
		library.add_animation(name, copy)
		copied += 1
	var error := ResourceSaver.save(library, file)
	print("fit_clip: %d clips in %s (%s)" % [copied, file, error_string(error)])
	quit(error)
