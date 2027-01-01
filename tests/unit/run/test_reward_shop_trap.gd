extends GdUnitTestSuite
## A reward stop with a weapon shop: pressing confirm twice never leaves the shop behind unseen.

const SAVE := "user://test_reward_shop_trap_tmp.cfg"

var went: Array[String] = []


func before_test() -> void:
	SaveStore.path_override = SAVE
	went.clear()
	RunSession.clear()


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.clear()


## A new run standing on an unopened reward stop, with or without a weapon shop.
func _start(with_shop: bool) -> RunState:
	RunSession.start(&"short")
	var run := RunSession.state
	for node in run.map.nodes:
		if node.kind == RunNode.Kind.REWARD:
			node.has_item_shop = with_shop
			run.current_node = node.id
			run._node_open = true
			break
	return run


func _open() -> RunScreen:
	var screen: RunScreen = load(RunSession.REWARD_SCENE).instantiate()
	screen._fade_to = func(to: String) -> void: went.append(to)
	add_child(screen)
	auto_free(screen)
	await _frames(4)
	return screen


func _frames(count := 2) -> void:
	for i in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event)


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func test_the_highlight_starts_on_the_shop() -> void:
	var run := _start(true)
	await _open()
	assert_str(str(_focused().name)).is_equal("VisitItemShop")
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	await _frames(3)
	assert_bool(run.item_shop_here()).is_true()
	assert_array(went).not_contains([RunSession.MAP_SCENE])


func test_two_presses_on_continue_keep_an_unseen_shop() -> void:
	var run := _start(true)
	var screen := await _open()
	(screen.find_child("Continue", true, false) as Button).grab_focus()
	_key(KEY_ENTER)
	await _frames(3)
	assert_str((_focused() as Button).text).is_equal("Stay")
	_key(KEY_ENTER)
	await _frames(3)
	assert_bool(run.item_shop_here()).is_true()
	assert_array(went).is_empty()


func test_continue_leaves_at_once_after_the_shop_was_seen() -> void:
	var run := _start(true)
	var first := await _open()
	_key(KEY_ENTER)  # visit the shop
	await _frames(3)
	remove_child(first)
	went.clear()
	var back := await _open()
	(back.find_child("Continue", true, false) as Button).grab_focus()
	_key(KEY_ENTER)
	await _frames(3)
	assert_bool(run.item_shop_here()).is_false()
	assert_array(went).contains([RunSession.MAP_SCENE])


func test_without_a_shop_the_highlight_starts_on_continue() -> void:
	_start(false)
	await _open()
	assert_str(str(_focused().name)).is_equal("Continue")
