extends SceneTree
## Gives Mash's other outfits her face. All four models carry the same face meshes with the same shapes, only the mesh
## names differ (the number in front, and "face_bs" / "face_bs1" / "face_bs3"), so every face track of the default is
## copied under each outfit's mesh name, into the same library. A model skips the tracks that name meshes or shapes it
## lacks, so one library and one face entry (mash_default, which the outfits inherit) serve all four.
## Run after every `tools/anim/face_shapes.sh mash`, which rebuilds the library with the default's names only:
##   tools/heavy.sh tools/godot.sh headless --script res://pipeline/mash/add_outfit_faces.gd

const LIB := "res://assets/characters/mash/mash_face.res"
const DEFAULT := "res://assets/characters/mash/mash_model.tscn"
const OUTFITS: Array[String] = ["gauntlets", "full_armour", "ringmaster"]
const OUTFIT_MODEL := "res://assets/characters/mash/skins/%s/mash_%s_model.tscn"


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	quit(_run())


func _run() -> int:
	var lib := load(LIB) as AnimationLibrary
	var base := _face_meshes(DEFAULT)
	for outfit in OUTFITS:
		var other := _face_meshes(OUTFIT_MODEL % [outfit, outfit])
		var to := {}  # default mesh path -> this outfit's mesh path
		for part in base:
			if not other.has(part):
				printerr("add_outfit_faces: %s has no mesh for '%s'" % [outfit, part])
				return 1
			to[base[part]] = other[part]
		var added := 0
		for id in lib.get_animation_list():
			var anim := lib.get_animation(id)
			for t in anim.get_track_count():
				var path := anim.track_get_path(t)
				var from := String(path.get_concatenated_names())
				if not to.has(from):
					continue
				var copy := NodePath("%s:%s" % [to[from], path.get_concatenated_subnames()])
				if copy == path or anim.find_track(copy, anim.track_get_type(t)) >= 0:
					continue
				anim.copy_track(t, anim)
				anim.track_set_path(anim.get_track_count() - 1, copy)
				added += 1
		print("add_outfit_faces: %s, %d face meshes, %d tracks added" % [outfit, to.size(), added])
	return ResourceSaver.save(lib, LIB)


## Face meshes of a model by what they are (kind of shape and side), as paths from the body player's root.
func _face_meshes(scene: String) -> Dictionary:
	var model := (load(scene) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	var body := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var player_root := body.get_node(body.root_node)
	var out := {}
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.get_blend_shape_count() == 0:
			continue
		var kind := String((mi.mesh as ArrayMesh).get_blend_shape_name(0)).get_slice("_", 0)
		var middle := mi.mesh.get_aabb().get_center().x
		var side := "" if absf(middle) < 0.01 else ("left" if middle > 0.0 else "right")
		out[kind + side] = String(player_root.get_path_to(mi))
	model.free()
	return out
