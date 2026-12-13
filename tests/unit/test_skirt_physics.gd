extends GdUnitTestSuite
## The Lasignora skirt physics data loads, is valid, and its bones exist in her model.


func test_skirt_data_loads_and_validates() -> void:
	var data := load("res://content/presentation/lasignora_skirt.tres") as SkirtPhysicsData
	assert_object(data).is_not_null()
	assert_array(data.validate()).is_empty()
	var skin := load("res://content/skins/lasignora_default.tres") as SkinData
	assert_object(skin.skirt_physics).is_same(data)


func test_bones_exist_in_model() -> void:
	var data := load("res://content/presentation/lasignora_skirt.tres") as SkirtPhysicsData
	var model: Node = (load("res://assets/characters/lasignora/lasignora_model.tscn") as PackedScene).instantiate()
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for c in data.chains:
		assert_int(skeleton.find_bone(c["root"])).is_greater_equal(0)
		assert_int(skeleton.find_bone(c["end"])).is_greater_equal(0)
	for c in data.colliders:
		assert_int(skeleton.find_bone(c["bone"])).is_greater_equal(0)
	model.free()
