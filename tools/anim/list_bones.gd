extends SceneTree
## Prints the skeleton of a .glb/.gltf/.fbx as one JSON line, for tools/anim/match_bonemap.py:
##   BONES_JSON {"bones":[{"name":..,"parent":..,"pos":[x,y,z]}, ...], "animations":[names...]}
## pos = rest position in skeleton space. Usage (headless): --script res://tools/anim/list_bones.gd -- --file=res://x.fbx
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var file := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--file="):
			file = a.substr(7)
	var ext := file.get_extension().to_lower()
	var doc: GLTFDocument
	var state := GLTFState.new()
	if ext == "fbx":
		doc = ClassDB.instantiate("FBXDocument")
		state = ClassDB.instantiate("FBXState")
	else:
		doc = GLTFDocument.new()
	if doc.append_from_file(file, state, 0, file.get_base_dir()) != OK:
		printerr("list_bones: cannot read ", file)
		quit(1)
		return
	var node := doc.generate_scene(state)
	root.add_child(node)
	var sks := node.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		printerr("list_bones: no skeleton in ", file)
		quit(1)
		return
	var sk: Skeleton3D = sks[0]
	for s in sks:
		if s.get_bone_count() > sk.get_bone_count():
			sk = s
	var bones := []
	for i in sk.get_bone_count():
		var p := sk.get_bone_parent(i)
		var o := sk.get_bone_global_rest(i).origin
		bones.append({"name": sk.get_bone_name(i), "parent": sk.get_bone_name(p) if p >= 0 else "", "pos": [o.x, o.y, o.z]})
	var anims := []
	for ap in node.find_children("*", "AnimationPlayer", true, false):
		for n in ap.get_animation_list():
			if n != "RESET":
				anims.append(String(n))
	print("BONES_JSON ", JSON.stringify({"bones": bones, "animations": anims}))
	quit(0)
