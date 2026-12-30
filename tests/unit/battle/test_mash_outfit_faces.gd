extends GdUnitTestSuite
## Mash's four looks wear one face (the default's, by SkinData.base). Each model names its face meshes differently, so
## the library holds a copy of every track per look (pipeline/mash/add_outfit_faces.gd). This catches a library that
## was rebuilt without that step: the outfits would then have no expressions, and nothing else would say so.

const SKINS: Array[String] = ["mash_default", "mash_gauntlets", "mash_full_armour", "mash_ringmaster"]


func test_every_outfit_moves_as_much_of_its_face_as_the_default() -> void:
	var faces := FaceExpressions.load_all()
	var wanted := {}
	for skin_id in SKINS:
		var skin := load("res://content/skins/%s.tres" % skin_id) as SkinData
		var face := faces.set_for_any(skin.lineage_ids())
		assert_object(face).is_not_null()
		var model: Node3D = auto_free(skin.worn().model_scene.instantiate())
		add_child(model)
		var body := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var found := _resolving(body.get_node(body.root_node), face.library)
		if wanted.is_empty():
			wanted = found
			assert_int(wanted[&"neutral"]).is_greater(0)
		assert_dict(found).override_failure_message("%s: %s, default %s" % [skin_id, found, wanted]).is_equal(wanted)


## Expression id -> how many of its tracks name a mesh and a face shape this model has.
func _resolving(root: Node, library: AnimationLibrary) -> Dictionary:
	var out := {}
	for id in library.get_animation_list():
		var anim := library.get_animation(id)
		out[id] = 0
		for t in anim.get_track_count():
			var path := anim.track_get_path(t)
			var mesh := root.get_node_or_null(NodePath(String(path.get_concatenated_names()))) as MeshInstance3D
			if mesh != null and mesh.find_blend_shape_by_name(path.get_concatenated_subnames()) >= 0:
				out[id] += 1
	return out
