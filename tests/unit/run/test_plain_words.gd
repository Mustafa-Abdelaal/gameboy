extends GdUnitTestSuite
## The run screens show no developer words.

const SAVE := "user://test_plain_words_tmp.cfg"


func before_test() -> void:
	SaveStore.path_override = SAVE


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.clear()


func _open(path: String) -> Node:
	var screen: Node = load(path).instantiate()
	add_child(screen)
	auto_free(screen)
	for i in 4:
		await get_tree().process_frame
	return screen


func _assert_plain(screen: Node) -> void:
	for type: String in ["Label", "Button"]:
		for node: Node in screen.find_children("*", type, true, false):
			var text := str(node.get("text")).to_lower()
			for word: String in ["(placeholder)", "pool", "node"]:
				assert_bool(text.contains(word)).override_failure_message("'%s' in: %s" % [word, text]).is_false()


func test_the_shop_lists_moves_without_developer_words() -> void:
	RunSession.start(&"short")
	var run := RunSession.state
	var kiana := Content.registry.character(&"kiana")
	run.shop.offers[0] = kiana
	var hub := await _open("res://game/run_ui/team_hub.tscn") as RunTeamHub
	hub._open_shop()
	await get_tree().process_frame
	hub._modal.call("_show_detail", kiana)
	_assert_plain(hub._modal)
	run.gold = 100
	while run.pool.remove(kiana.id):
		pass
	assert_str(hub._modal.call("_buy_block", 0)).is_equal("Sold out")


func test_the_item_shop_says_stop() -> void:
	RunSession.start(&"short")
	RunSession.state.enter_item_shop()
	_assert_plain(await _open(RunSession.ITEM_SHOP_SCENE))
