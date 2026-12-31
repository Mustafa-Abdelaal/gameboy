extends GdUnitTestSuite
## The way into a battle: the banner shows the chosen heroes, keeps every press to itself and leaves at once
## when one comes. It leads to the main menu here, so no battle has to start.

const NEXT := "res://game/main/main_menu.tscn"


func _heroes(ids: Array) -> Array[CharacterData]:
	var found: Array[CharacterData] = []
	for id: String in ids:
		found.append(load("res://content/characters/%s.tres" % id))
	return found


## A banner that notes when it would leave instead of changing the scene.
class StayingBanner:
	extends TeamBanner

	func _go() -> void:
		_gone = true


func _open(ids: Array) -> StayingBanner:
	var banner := StayingBanner.new()
	banner._path = NEXT
	for hero in _heroes(ids):
		banner._add_strip(hero, 1.0)
	add_child(banner)
	auto_free(banner)
	return banner


func _enter() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ENTER
	event.physical_keycode = KEY_ENTER
	event.pressed = true
	get_viewport().push_input(event)


func test_every_chosen_hero_gets_a_strip_with_a_picture() -> void:
	var ids := ["archer", "saber", "welt", "mash"]
	TeamBanner.read_ahead(NEXT, _heroes(ids))  # as the game does: the pictures arrive a few frames later
	var banner := _open(ids)
	for i in 600:  # tune-ok
		if banner._strips.all(func(s: TeamBanner.Strip) -> bool: return s.picture != null):
			break
		await get_tree().process_frame
	TeamBanner.stop_reading()  # the next test starts with nothing on its way
	while TeamBanner._reading != "":
		await get_tree().process_frame
	assert_array(banner._strips.map(func(s: TeamBanner.Strip) -> String: return str(s.hero.id))).is_equal(ids)
	for strip in banner._strips:
		assert_object(strip.picture).override_failure_message("%s has no picture" % strip.hero.id).is_not_null()


func test_it_leaves_by_itself() -> void:
	var banner := _open(["archer"])
	await get_tree().process_frame
	assert_bool(banner._gone).is_false()
	banner._time = banner._config.hold_time
	for i in 3:  # tune-ok
		await get_tree().process_frame
	assert_bool(banner._gone).is_true()


func test_a_press_sends_it_off_at_once_and_reaches_nothing_else() -> void:
	var button: Button = auto_free(Button.new())
	add_child(button)
	button.grab_focus()
	var clicks := [0]
	button.pressed.connect(func() -> void: clicks[0] += 1)
	var banner := _open(["archer"])
	_enter()
	for i in 3:  # tune-ok
		await get_tree().process_frame
	assert_bool(banner._gone).is_true()
	assert_float(banner._time).is_less(banner._config.hold_time)
	assert_int(clicks[0]).is_equal(0)
