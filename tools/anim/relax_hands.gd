extends SceneTree
## Gives a relaxed, slightly curled hand to every clip of a library that has no finger motion of
## its own. Without it those clips leave the fingers straight. Clips with finger tracks are left alone.
## Usage: tools/godot.sh headless --script res://tools/anim/relax_hands.gd -- \
##     --model=res://assets/characters/<id>/<id>_model.tscn --lib=res://.../<id>_imported.res [--out=res://...] [--fist=idle,light,...]
## --fist: clips whose name holds one of these words get closed fists instead (the "fist" hand of move_limits.json).

const PoseLib := preload("res://tools/anim/pose_lib.gd")
## How far each finger curls (1 = a fist). The hand closes a little more toward the little finger.
const CURL := {"Thumb": 0.25, "Index": 0.16, "Middle": 0.22, "Ring": 0.27, "Little": 0.3}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if not (args.has("model") and args.has("lib")):
		printerr("usage: --model=res://x_model.tscn --lib=res://x.res [--out=res://y.res]")
		quit(1)
		return
	var model := (load(args["model"]) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var rig := PoseLib.new()
	var err := rig.setup(skel)
	if err != "":
		printerr("relax_hands: ", err)
		quit(1)
		return
	var path := PoseLib.default_skel_path(model, skel)
	var lib := (load(args["lib"]) as AnimationLibrary).duplicate(true) as AnimationLibrary
	var fist: Dictionary = PoseLib.load_json(PoseLib.HANDS_FILE)["hands"]["fist"]
	var fist_words := String(args.get("fist", "")).split(",", false)
	var done := 0
	for clip in lib.get_animation_list():
		var anim := lib.get_animation(clip)
		if _has_fingers(anim):
			continue
		var hand := CURL
		for word in fist_words:
			if String(clip).contains(word):
				hand = fist
		for i in rig.n_bones:
			var bone := rig.names[i]
			if not PoseLib._is_finger(bone):
				continue
			var t := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(t, NodePath(path + ":" + bone))
			anim.rotation_track_insert_key(t, 0.0, rig.rest_local[i].basis.get_rotation_quaternion()
				* rig._finger_curl(i, bone, _curl_of(bone, hand), bone.begins_with("Left")))
		done += 1
	var save_err := ResourceSaver.save(lib, args.get("out", args["lib"]))
	print("RELAX %s: %d of %d clips had no fingers" % [
		"OK" if save_err == OK else "FAILED", done, lib.get_animation_list().size()])
	model.free()
	quit(0 if save_err == OK else 1)


func _has_fingers(anim: Animation) -> bool:
	for t in anim.get_track_count():
		if PoseLib._is_finger(String(anim.track_get_path(t).get_concatenated_subnames())):
			return true
	return false


func _curl_of(bone: String, hand: Dictionary) -> float:
	for finger: String in hand:
		if bone.contains(finger):
			return hand[finger]
	return 0.0
