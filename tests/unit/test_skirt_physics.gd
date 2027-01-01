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


func test_welt_cloth_data_loads_and_bones_exist() -> void:
	var data := load("res://content/presentation/welt_cloth.tres") as SkirtPhysicsData
	assert_object(data).is_not_null()
	assert_array(data.validate()).is_empty()
	assert_str(String(data.center)).is_equal("character")
	assert_str(String(data.end_bone_direction)).is_equal("+x")
	assert_vector(data.wind).is_equal(Vector3.ZERO)  # wind was never tried on screen
	var model: Node = (load("res://assets/characters/welt/welt_model.tscn") as PackedScene).instantiate()
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for c in data.chains:
		assert_int(skeleton.find_bone(c["root"])).is_greater_equal(0)
		assert_int(skeleton.find_bone(c["end"])).is_greater_equal(0)
	for c in data.colliders:
		assert_int(skeleton.find_bone(c["bone"])).is_greater_equal(0)
	model.free()


func test_validate_flags_bad_values() -> void:
	var data := load("res://content/presentation/saber_cloth.tres").duplicate() as SkirtPhysicsData
	data.center = &"moon"
	data.end_bone_direction = &"sideways"
	data.wind_sway_hz = -1.0
	var problems := data.validate()
	assert_int(problems.size()).is_equal(3)
	data.center = &"world"
	data.end_bone_direction = &"from_parent"
	data.wind_sway_hz = 0.5
	assert_array(data.validate()).is_empty()


func test_saber_cloth_data_loads_and_bones_exist() -> void:
	var data := load("res://content/presentation/saber_cloth.tres") as SkirtPhysicsData
	assert_object(data).is_not_null()
	assert_array(data.validate()).is_empty()
	var skin := load("res://content/skins/saber_default.tres") as SkinData
	assert_object(skin.skirt_physics).is_same(data)
	assert_int(data.chains.size()).is_greater(10)  # skirt, ribbons and hair
	var model: Node = (load("res://assets/characters/saber/saber_model.tscn") as PackedScene).instantiate()
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	assert_array(data.missing_bones(skeleton)).is_empty()
	model.free()


func test_missing_bones_finds_a_wrong_name() -> void:
	var data := load("res://content/presentation/saber_cloth.tres").duplicate() as SkirtPhysicsData
	data.chains = [{"root": &"SkirtF_00_JNT", "end": &"NoSuchBone", "stiffness": 0.5, "drag": 0.3, "gravity": 0.3, "radius": 0.02}]
	var model: Node = (load("res://assets/characters/saber/saber_model.tscn") as PackedScene).instantiate()
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	assert_array(data.missing_bones(skeleton)).contains_exactly(["NoSuchBone"])
	model.free()


func test_validate_flags_a_chain_with_bad_numbers() -> void:
	var data := load("res://content/presentation/saber_cloth.tres").duplicate() as SkirtPhysicsData
	data.chains = [{"root": &"a", "end": &"b", "stiffness": -1.0, "drag": 2.0, "gravity": 0.3, "radius": 0.02}]
	assert_int(data.validate().size()).is_greater(0)


func test_every_cloth_chain_ends_inside_its_root_subtree() -> void:
	for hero in ["mydei", "saber", "archer", "welt"]:
		var data := load("res://content/presentation/%s_cloth.tres" % hero) as SkirtPhysicsData
		var model: Node = (load("res://assets/characters/%s/%s_model.tscn" % [hero, hero]) as PackedScene).instantiate()
		var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		assert_array(data.chains_outside_root(skeleton)).is_empty()
		model.free()
	var bad := SkirtPhysicsData.new()
	var mydei: Node = (load("res://assets/characters/mydei/mydei_model.tscn") as PackedScene).instantiate()
	var sk := mydei.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	bad.chains = [{"root": &"skirtL_b_01_JNT", "end": &"skirtL_b_02_JNT"}]  # siblings, not a chain
	assert_int(bad.chains_outside_root(sk).size()).is_equal(1)
	mydei.free()


## Alice's sleeves, hat and the root of her back skirt are chains of one bone: each has its own length and direction.
func test_alice_cloth_data_loads_and_bones_exist() -> void:
	var data := load("res://content/presentation/alice_cloth.tres") as SkirtPhysicsData
	assert_array(data.validate()).is_empty()
	var skin := load("res://content/skins/alice_default.tres") as SkinData
	assert_object(skin.skirt_physics).is_same(data)
	var roots := data.chains.map(func(c: Dictionary) -> String: return String(c["root"]))
	for root: String in ["Bone_SkirtC01_L", "Bone_SkirtC01_R", "Bone_SleeveBack01_L", "Bone_SleeveBack01_R", "Bone_HatA01_R"]:
		assert_array(roots).contains([root])
	var model: Node = (load("res://assets/characters/alice/alice_model.tscn") as PackedScene).instantiate()
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	assert_array(data.missing_bones(skeleton)).is_empty()
	model.free()


func test_a_chain_of_one_bone_needs_a_length() -> void:
	var data := load("res://content/presentation/saber_cloth.tres").duplicate() as SkirtPhysicsData
	var one := {"root": &"SkirtF_00_JNT", "end": &"SkirtF_00_JNT", "stiffness": 0.5, "drag": 0.3, "gravity": 0.3, "radius": 0.02}
	data.end_bone_length = 0.0  # Saber's own length for every chain would hide the missing one
	data.chains = [one]
	assert_int(data.validate().size()).is_equal(1)
	one["length"] = 0.1
	assert_array(data.validate()).is_empty()
	one["direction"] = &"sideways"
	assert_int(data.validate().size()).is_equal(1)


## Heroes whose scarf, coat, vest, kimono or dress used to stand still: the default skin wears cloth data that fits its model.
func test_heroes_with_hanging_cloth_wear_data_that_fits_their_model() -> void:
	for hero in ["joseph", "jotaro", "jiraiya_sage", "shisui", "hashirama", "gintoki", "himeko", "mydei", "jingliu"]:
		var skin := load("res://content/skins/%s_default.tres" % hero) as SkinData
		assert_object(skin.skirt_physics).override_failure_message(hero).is_not_null()
		assert_array(skin.skirt_physics.validate()).is_empty()
		var model := skin.model_scene.instantiate()
		var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		assert_array(skin.skirt_physics.missing_bones(skeleton)).is_empty()
		assert_array(skin.skirt_physics.chains_outside_root(skeleton)).is_empty()
		model.free()


## The scarf is modelled flying straight back, so its own weight has to beat the pull back to the modelled pose.
func test_josephs_scarf_is_heavier_than_its_pull_back() -> void:
	var data := load("res://content/presentation/joseph_cloth.tres") as SkirtPhysicsData
	var scarf := data.chains.filter(func(c: Dictionary) -> bool: return c["root"] == &"muffler02")
	assert_int(scarf.size()).is_equal(1)
	assert_float(float(scarf[0]["gravity"])).is_greater(float(scarf[0]["stiffness"]) * 5.0)
