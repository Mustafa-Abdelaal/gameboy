extends SceneTree
## Writes a library with ONE clip, "RESET", holding the rest pose of every bone of a character's model scene,
## and (optionally) turns on deterministic mode on its AnimationPlayer. Godot's deterministic player blends every
## clip from the RESET pose, so a bone a clip does not key goes back to rest instead of staying where the last clip left it.
##   godot --headless --script res://tools/anim/make_reset.gd -- --character=welt [--model=res://x.tscn] [--out-lib=res://x.res]
## Then in the model scene: `libraries/ = ExtResource("<the library>")` and `deterministic = true` on the AnimationPlayer
## (this script edits the scene text for you unless --no-attach). Run again after the skeleton changes.

const PoseLib := preload("res://tools/anim/pose_lib.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--"):
			var p := s.substr(2).split("=", true, 1)
			a[p[0]] = p[1] if p.size() > 1 else "1"
	var cid := String(a.get("character", ""))
	var model_path := String(a.get("model", "res://assets/characters/%s/%s_model.tscn" % [cid, cid]))
	var lib_path := String(a.get("out-lib", "res://assets/characters/%s/%s_reset.res" % [cid, cid]))
	var root_node := (load(model_path) as PackedScene).instantiate() as Node3D
	get_root().add_child(root_node)
	var sk := PoseLib.find_skeleton(root_node)
	var skel_path := PoseLib.default_skel_path(root_node, sk)
	var anim := Animation.new()
	anim.length = 0.05
	for i in sk.get_bone_count():
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, "%s:%s" % [skel_path, sk.get_bone_name(i)])
		var rq := sk.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
		anim.rotation_track_insert_key(tr, 0.0, rq)
		if sk.get_bone_parent(i) < 0 or sk.get_bone_name(i) in ["Hips", "Root_M"]:
			var tp := anim.add_track(Animation.TYPE_POSITION_3D)
			anim.track_set_path(tp, "%s:%s" % [skel_path, sk.get_bone_name(i)])
			anim.position_track_insert_key(tp, 0.0, sk.get_bone_rest(i).origin)
	var lib := AnimationLibrary.new()
	lib.add_animation("RESET", anim)
	print("RESET clip: %d tracks for %d bones -> %s (save %d)" % [anim.get_track_count(), sk.get_bone_count(), lib_path, ResourceSaver.save(lib, lib_path)])
	if not a.has("no-attach"):
		var text := FileAccess.get_file_as_string(model_path)
		if not text.contains("deterministic = true"):
			var out: PackedStringArray = []
			var last_ext := -1
			for i in text.split("\n").size():
				if text.split("\n")[i].begins_with("[ext_resource"):
					last_ext = i
			var lines := text.split("\n")
			for i in lines.size():
				out.append(lines[i])
				if i == last_ext:
					out.append("[ext_resource type=\"AnimationLibrary\" path=\"%s\" id=\"9_reset\"]" % lib_path)
				if lines[i].begins_with("[node name=\"AnimationPlayer\""):
					out.append("libraries/ = ExtResource(\"9_reset\")")
					out.append("deterministic = true")
			var f := FileAccess.open(model_path, FileAccess.WRITE)
			f.store_string("\n".join(out))
			print("scene edited: ", model_path)
	quit()
