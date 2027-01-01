extends SceneTree
## Says whether every track of Jotaro's face library finds its shape on each of his looks.
## tools/godot.sh headless --script res://pipeline/jotaro/face_check.gd


func _initialize() -> void:
	var lib := load("res://assets/characters/jotaro/jotaro_face.res") as AnimationLibrary
	var face := lib.get_animation(lib.get_animation_list()[0])
	for scene: String in ["res://assets/characters/jotaro/jotaro_model.tscn",
			"res://assets/characters/jotaro/skins/part3/jotaro_part3_model.tscn"]:
		var model := (load(scene) as PackedScene).instantiate()
		var body := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var from := body.get_node(body.root_node)
		var found := 0
		for t in face.get_track_count():
			var path := face.track_get_path(t)
			var mesh := from.get_node_or_null(NodePath(path.get_concatenated_names())) as MeshInstance3D
			if mesh != null and mesh.find_blend_shape_by_name(path.get_concatenated_subnames().get_slice(":", 1)) >= 0:
				found += 1
		print("%s: %d of %d tracks, first %s, Face at %s" % [scene.get_file(), found, face.get_track_count(),
				face.track_get_path(0), from.get_path_to(model.find_child("Face", true, false))])
		model.free()
	quit(0)
