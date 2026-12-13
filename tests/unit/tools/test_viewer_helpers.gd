extends GdUnitTestSuite
## The character viewer's bone-naming guess.

const H := preload("res://tools/viewer/viewer_helpers.gd")


func test_mixamo_names() -> void:
	assert_str(H.guess_bone_style(PackedStringArray(["mixamorig:Hips", "mixamorig:Spine"]))).is_equal("mixamo")


func test_godot_humanoid_names() -> void:
	var names := H.GODOT_HUMANOID_NAMES
	assert_str(H.guess_bone_style(names)).is_equal("godot-humanoid")


func test_other_and_none() -> void:
	assert_str(H.guess_bone_style(PackedStringArray(["WAIST", "SPINE1"]))).is_equal("other")
	assert_str(H.guess_bone_style(PackedStringArray())).is_equal("none")


func test_strip_prefix() -> void:
	assert_str(H.strip_mixamo_prefix("mixamorig:Hips")).is_equal("Hips")
	assert_str(H.strip_mixamo_prefix("Hips")).is_equal("Hips")


func test_skin_belongs_and_short_name() -> void:
	assert_bool(H.skin_belongs("sonic", "res://assets/characters/sonic/skins/super/sonic_super_model.tscn")).is_true()
	assert_bool(H.skin_belongs("sonic", "res://assets/characters/sonic_x/sonic_x_model.tscn")).is_false()
	assert_str(H.skin_short_name("sonic", "sonic_super")).is_equal("super")
	assert_str(H.skin_short_name("sonic", "other")).is_equal("other")


func test_missing_bones() -> void:
	var base := PackedStringArray(["Hips", "Spine", "Head"])
	assert_int(H.missing_bones(base, PackedStringArray(["Head", "Hips", "Spine", "Quill"])).size()).is_equal(0)
	assert_array(H.missing_bones(base, PackedStringArray(["Hips", "Head"]))).contains_exactly(["Spine"])


func test_find_skin_index() -> void:
	var entries := [{"name": "default"}, {"name": "super"}]
	assert_int(H.find_skin_index(entries, "super")).is_equal(1)
	assert_int(H.find_skin_index(entries, "nope")).is_equal(-1)
