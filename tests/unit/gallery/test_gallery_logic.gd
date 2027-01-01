extends GdUnitTestSuite


func _w(id: StringName, name: String, rarity: int, owner: StringName) -> WeaponData:
	var w := WeaponData.new()
	w.id = id
	w.display_name = name
	w.rarity = rarity
	w.signature_owner = owner
	return w


func test_sorts_by_rarity_then_name() -> void:
	var list := GalleryLogic.sort_weapons([_w(&"a", "Zed", 1, &"x"), _w(&"b", "Bow", 3, &"y"), _w(&"c", "Axe", 3, &"z")])
	assert_array(list.map(func(w): return w.id)).is_equal([&"c", &"b", &"a"])


func test_owner_lookup() -> void:
	var list := [_w(&"a", "A", 1, &"saber"), _w(&"b", "B", 1, &"welt")]
	assert_object(GalleryLogic.weapon_of(&"welt", list)).is_same(list[1])
	assert_object(GalleryLogic.weapon_of(&"nobody", list)).is_null()
	var hero := CharacterData.new()
	hero.id = &"saber"
	assert_object(GalleryLogic.owner_of(list[0], [hero])).is_same(hero)


func test_registry_has_weapons() -> void:
	assert_int(GalleryLogic.all_weapons().size()).is_greater(0)
