extends GdUnitTestSuite
## The place behind the menu screens: putting, clearing and letting go of heroes.

const FRAMES := 240  # tune-ok: more than a figure of light takes

var _place: MenuPlace


func before_test() -> void:
	_place = MenuPlace.new()
	add_child(_place)
	auto_free(_place)
	var screen: Node = auto_free(Node.new())
	add_child(screen)
	_place.claim(screen, &"menu", 1)


func test_a_put_hero_stands_and_a_clear_takes_him_away() -> void:
	var model := Node3D.new()
	_place.put(1, model, SkinData.new(), "archer/base")
	assert_object(_place.model_at(1)).is_same(model)
	assert_str(String(_place.standing(1))).is_equal("archer")
	_place.clear(1)
	assert_object(_place.model_at(1)).is_null()
	assert_str(String(_place.standing(1))).is_empty()


func test_the_same_hero_put_twice_changes_nothing() -> void:
	var model := Node3D.new()
	var again := Node3D.new()
	_place.put(1, model, SkinData.new(), "archer/base")
	_place.put(1, again, SkinData.new(), "archer/base")
	assert_object(_place.model_at(1)).is_same(model)
	assert_bool(is_instance_valid(again)).is_false()


func test_a_new_hero_takes_the_place_once_the_old_one_is_light() -> void:
	var first := Node3D.new()
	var second := Node3D.new()
	_place.put(1, first, SkinData.new(), "archer/base")
	_place.put(1, second, SkinData.new(), "mash/base")
	assert_str(String(_place.standing(1))).is_equal("mash")
	for i in FRAMES:
		if _place.model_at(1) == second:
			break
		await get_tree().process_frame
	assert_object(_place.model_at(1)).is_same(second)


func test_rest_lets_go_of_the_heroes_and_stops() -> void:
	var model := Node3D.new()
	var coming := Node3D.new()
	_place.put(1, model, SkinData.new(), "archer/base")
	_place.put(1, coming, SkinData.new(), "mash/base")
	_place.rest()
	assert_bool(_place.is_resting()).is_true()
	assert_object(_place.model_at(1)).is_null()
	assert_bool(is_instance_valid(coming)).is_false()
	await get_tree().process_frame
	assert_bool(is_instance_valid(model)).is_false()


func test_it_rests_when_its_screen_is_gone_and_no_other_takes_it() -> void:
	var screen := Node.new()
	add_child(screen)
	_place.claim(screen, &"menu", 1)
	_place.put(1, Node3D.new(), SkinData.new(), "archer/base")
	screen.free()
	for i in FRAMES:
		if _place.is_resting():
			break
		await get_tree().process_frame
	assert_bool(_place.is_resting()).is_true()
	assert_object(_place.model_at(1)).is_null()
