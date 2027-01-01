extends GdUnitTestSuite
## Why a saved run was dropped is said in words, and the run screens show their key hints inside the window.

const SAVE := "user://test_run_hints_tmp.cfg"


func before_test() -> void:
	SaveStore.path_override = SAVE
	RunSession.profile = MetaProfile.new()


func after_test() -> void:
	SaveStore.delete_run()
	SaveStore.delete_profile()
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	var tree := get_tree()
	if tree.scene_changed.is_connected(RunSession.show_load_message):
		tree.scene_changed.disconnect(RunSession.show_load_message)
	RunSession.load_message = ""
	RunSession.profile = null
	RunSession.clear()


func test_a_save_naming_a_missing_hero_says_why() -> void:
	RunSession.start(&"short")
	var data := RunSession.state.to_dict()
	for row: Variant in data["board"]:
		if row != null:
			row["id"] = "nobody"
	SaveStore.save_run(data)
	assert_bool(RunSession.resume()).is_false()
	assert_str(RunSession.load_message).contains("it names a hero that is no longer in the game")
	assert_bool(get_tree().scene_changed.is_connected(RunSession.show_load_message)).is_true()
	var screen: Control = auto_free(Control.new())
	add_child(screen)
	RunSession.show_load_message(screen)
	assert_object(screen.find_child("ChoiceBox", true, false)).is_not_null()
	assert_str(RunSession.load_message).is_empty()


func test_squad_pick_hints_stay_inside_the_window_with_a_full_squad() -> void:
	var screen: RunSquadPickScreen = auto_free(load(RunSession.SQUAD_SCENE).instantiate())
	var viewport := _viewport(screen)
	await _frames()
	screen._random()
	for pad: bool in [false, true]:
		var lines := screen.find_children("*", "HBoxContainer", true, false).filter(func(n: Node) -> bool: return n is KeyHints)
		assert_int(lines.size()).is_equal(2)
		for hints: KeyHints in lines:
			hints._use(pad)
		await _frames()
		var window := Rect2(Vector2.ZERO, viewport.size).grow(1.0)
		for hints: KeyHints in lines:
			for label: Label in hints.find_children("*", "Label", true, false):
				assert_bool(window.encloses(label.get_global_rect())).override_failure_message(
						"'%s' at %s is outside %s" % [label.text, label.get_global_rect(), viewport.size]).is_true()


func test_the_run_screens_show_key_hints() -> void:
	RunSession.start_demo(5)
	var cfg := Content.registry.hub_presentation()
	var shop := ShopModal.new()
	shop.setup(RunSession.state, cfg)
	var weapons := WeaponModal.new()
	weapons.setup(RunSession.state, cfg)
	for screen: Node in [shop, weapons, load(RunSession.ITEM_SHOP_SCENE).instantiate(),
			load(RunSession.OVER_SCENE).instantiate(), load(RunSession.REWARD_SCENE).instantiate()]:
		auto_free(screen)
		_viewport(screen)
		await _frames()
		assert_object(screen.find_child("KeyHints", true, false)).override_failure_message(str(screen)).is_not_null()


func _viewport(screen: Node) -> SubViewport:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(1920, 1080)
	add_child(viewport)
	viewport.add_child(screen)
	return viewport


func _frames() -> void:
	for i in 5:
		await get_tree().process_frame
