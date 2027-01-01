extends GdUnitTestSuite
## The hub screen: what a won fight gave, moving heroes by keys and by dragging.

const HUB := "res://game/run_ui/team_hub.tscn"
const SAVE := "user://test_hub_screen_tmp.cfg"

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	SaveStore.path_override = SAVE
	registry = Content.registry
	config = registry.run_config()


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.clear()


func _run() -> RunState:
	return RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), &"short", 7)


func _hub(run: RunState) -> RunTeamHub:
	RunSession.state = run
	var hub: RunTeamHub = load(HUB).instantiate()
	add_child(hub)
	auto_free(hub)
	await _frames(4)
	return hub


func _frames(count := 2) -> void:
	for i in count:
		await get_tree().process_frame


func _report(hub: Node) -> String:
	var panel := hub.find_child("FightReport", true, false)
	return (panel.get_child(0) as Label).text if panel != null else ""


# --- what a won fight gave ---

func _win(run: RunState) -> void:
	for node in run.available_nodes():
		if node.kind != RunNode.Kind.REWARD:
			run.choose_node(node.id)
			break
	var sim := run.start_battle()
	for unit in sim.enemies:
		unit.hp = 0
	sim.outcome = BattleSim.Outcome.VICTORY
	run.finish_battle(sim)


func test_the_hub_says_what_the_fight_gave() -> void:
	var run := _run()
	_win(run)
	assert_int(run.last_fight_gold).is_greater(0)
	assert_int(run.last_weapon_drops.size()).is_equal(config.weapon_drops_per_node)
	var text := _report(await _hub(run))
	assert_str(text).contains("+%d gold" % run.last_fight_gold)
	assert_str(text).contains(run.last_weapon_drops[0].data.display_name)
	assert_str(text).not_contains("lost")


func test_a_new_run_has_no_fight_report() -> void:
	assert_str(_report(await _hub(_run()))).is_empty()


func test_a_drop_that_does_not_fit_is_said_and_stays_lost() -> void:
	var run := _run()
	run.bag.cap = 0
	_win(run)
	assert_int(run.bag.items.size()).is_equal(0)
	assert_int(run.last_weapon_drops.size()).is_equal(0)
	assert_int(run.last_lost_drops.size()).is_equal(config.weapon_drops_per_node)
	var text := _report(await _hub(run))
	assert_str(text).contains("bag full")
	assert_str(text).contains(run.last_lost_drops[0].data.display_name)


# --- ranks are dots, stars are rarity ---

func test_a_rank_is_written_with_dots() -> void:
	var hero := OwnedHero.make(config.roster[0], 2)
	var text := RunSession.hero_text(hero)
	assert_str(text).contains("●●" + "○".repeat(config.max_rank - 2))
	assert_str(text).not_contains("★")


# --- moving heroes ---

## A board with one hero in the front row and one on the first bench slot, plus a full front row when asked.
func _squad_run(full_front := false) -> RunState:
	var run := _run()
	var heroes: Array[CharacterData] = []
	for row in config.characters:
		heroes.append(row.character)
	run.level = 7  # tune-ok: room for the moves
	run.team.board.slots.fill(null)
	run.team.bench.slots.fill(null)
	for i in (config.front_size if full_front else 1):
		run.team.board.slots[i] = OwnedHero.make(heroes[i])
	run.team.bench.slots[0] = OwnedHero.make(heroes[config.front_size])
	return run


func _control(hub: Node, node_name: String) -> Control:
	return hub.find_child(node_name, true, false)


func _send(event: InputEvent) -> void:
	for down: bool in [true, false]:
		var sent := event.duplicate()
		sent.set("pressed", down)
		get_viewport().push_input(sent)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	_send(event)


func _pad(index: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	_send(event)


## Moves the highlight with the arrows until it stands on `target`; false when it cannot be reached.
func _walk_to(hub: Node, target: String) -> bool:
	var goal := _control(hub, target)
	var queue: Array = [get_viewport().gui_get_focus_owner()]
	var path := {queue[0]: []}
	while not queue.is_empty():
		var at: Control = queue.pop_front()
		if at == goal:
			for code: Key in path[at]:
				_key(code)
			return get_viewport().gui_get_focus_owner() == goal
		for side: Array in [[SIDE_LEFT, KEY_LEFT], [SIDE_TOP, KEY_UP], [SIDE_RIGHT, KEY_RIGHT], [SIDE_BOTTOM, KEY_DOWN]]:
			var next := at.find_valid_focus_neighbor(side[0])
			if next != null and not path.has(next):
				path[next] = path[at] + [side[1]]
				queue.append(next)
	return false


func test_keys_reach_every_tile_and_bench_slot_and_keep_the_highlight() -> void:
	var run := _squad_run()
	var hub := await _hub(run)
	for i in run.team.board.slots.size():
		assert_bool(_walk_to(hub, "Tile_%d" % i)).override_failure_message("tile %d" % i).is_true()
	for i in run.team.bench.slots.size():
		assert_bool(_walk_to(hub, "Bench_%d" % i)).override_failure_message("bench %d" % i).is_true()


func test_keys_move_a_bench_hero_and_swap_into_a_full_front_row() -> void:
	var run := _squad_run(true)
	var hub := await _hub(run)
	var benched := run.team.bench.slots[0]
	var standing := run.team.board.slots[1]
	assert_bool(_walk_to(hub, "Bench_0")).is_true()
	_key(KEY_ENTER)
	await _frames()
	assert_bool(_walk_to(hub, "Tile_1")).is_true()
	_key(KEY_ENTER)
	await _frames()
	assert_object(run.team.board.slots[1]).is_same(benched)
	assert_object(run.team.bench.slots[0]).is_same(standing)


func test_the_gamepad_picks_a_hero_and_back_drops_the_pick() -> void:
	var run := _squad_run()
	var hub := await _hub(run)
	_control(hub, "Bench_0").grab_focus()
	_pad(JOY_BUTTON_A)
	await _frames()
	assert_bool((_control(hub, "Sell") as Button).disabled).is_false()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(_control(hub, "Bench_0"))
	_pad(JOY_BUTTON_B)
	await _frames()
	assert_bool((_control(hub, "Sell") as Button).disabled).is_true()


func test_the_highlight_stays_inside_the_shop_window() -> void:
	var hub := await _hub(_squad_run())
	(_control(hub, "ShopButton") as Button).grab_focus()
	_key(KEY_ENTER)
	await _frames(4)
	var window: Node = _control(hub, "Close").get_parent()
	for code: Key in [KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN]:
		_key(code)
		var owner := get_viewport().gui_get_focus_owner()
		assert_bool(owner != null and not String(owner.name).begins_with("Bench_") and not String(owner.name).begins_with("Tile_")).is_true()
	assert_object(window).is_not_null()
	_key(KEY_ESCAPE)
	await _frames()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(_control(hub, "ShopButton"))


func _middle(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func _mouse(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


func _drag(from: Vector2, to: Vector2, board: HubBoardView = null) -> void:
	_mouse(from, true)
	var last := from
	for step in 6:
		var at := from.lerp(to, (step + 1) / 6.0)
		var event := InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.position = at
		event.global_position = at
		event.relative = at - last
		last = at
		get_viewport().push_input(event, true)
	# Headless has no mouse, so the engine asks the control under a drag about (0, 0). The board needs the
	# real position: hand it over ourselves. (A bench card does not look at the position.)
	if board != null and get_viewport().gui_is_dragging():
		var local := to - board.global_position
		var data: Variant = get_viewport().gui_get_drag_data()
		assert_bool(board._can_drop_data(local, data)).is_true()
		board._drop_data(local, data)
		get_viewport().gui_cancel_drag()
	_mouse(to, false)
	await _frames()


func test_dragging_moves_and_swaps_between_bench_and_board() -> void:
	var run := _squad_run()
	var hub := await _hub(run)
	var front := run.team.board.slots[0]
	var benched := run.team.bench.slots[0]
	await _drag(_middle(_control(hub, "Bench_0")), _middle(_control(hub, "Tile_0")), hub._board)  # bench onto a taken tile: swap
	assert_object(run.team.board.slots[0]).is_same(benched)
	assert_object(run.team.bench.slots[0]).is_same(front)
	await _drag(_middle(_control(hub, "Tile_0")), _middle(_control(hub, "Tile_2")), hub._board)  # tile to tile
	assert_object(run.team.board.slots[2]).is_same(benched)
	assert_object(run.team.board.slots[0]).is_null()
	await _drag(_middle(_control(hub, "Tile_2")), _middle(_control(hub, "Bench_3")))  # board back to the bench
	assert_object(run.team.bench.slots[3]).is_same(benched)


func test_a_drag_let_go_on_nothing_changes_nothing_and_a_click_still_works() -> void:
	var run := _squad_run()
	var hub := await _hub(run)
	var benched := run.team.bench.slots[0]
	await _drag(_middle(_control(hub, "Bench_0")), Vector2(2, 2))
	assert_object(run.team.bench.slots[0]).is_same(benched)
	assert_bool((_control(hub, "Sell") as Button).disabled).is_true()
	for target in ["Bench_0", "Tile_2"]:
		var at := _middle(_control(hub, target))
		_mouse(at, true)
		_mouse(at, false)
		await _frames()
	assert_object(run.team.board.slots[2]).is_same(benched)


# --- a map and a board you can read ---

func test_only_nodes_you_can_fight_take_the_highlight_and_none_overlap() -> void:
	var run := _run()
	var hub := await _hub(run)
	var open: Array[int] = []
	for node in run.available_nodes():
		open.append(node.id)
	var rects: Array[Rect2] = []
	for node in run.map.nodes:
		var button := _control(hub, "Node_%d" % node.id) as Button
		assert_int(button.focus_mode).is_equal(Control.FOCUS_ALL if open.has(node.id) else Control.FOCUS_NONE)
		for other in rects:
			assert_bool(other.intersects(button.get_global_rect())).override_failure_message("node %d" % node.id).is_false()
		rects.append(button.get_global_rect())


func test_every_place_of_the_board_takes_the_highlight() -> void:
	var run := _squad_run(true)
	var hub := await _hub(run)
	(_control(hub, "Bench_0") as Control).grab_focus()
	for i in run.team.board.slots.size():
		assert_bool(_walk_to(hub, "Tile_%d" % i)).override_failure_message("tile %d" % i).is_true()


func test_the_hub_shows_the_level_and_refuses_one_hero_too_many() -> void:
	var run := _squad_run(true)
	run.level = 2
	var hub := await _hub(run)
	assert_str((_control(hub, "LevelText") as Label).text).contains("Level 2")
	assert_str((_control(hub, "TeamCount") as Label).text).is_equal("Team 4/4")
	hub._on_slot(RunTeam.Place.BENCH, 0)
	assert_bool(hub._board._valid.has(config.front_size)).is_false()
	assert_bool(hub._board._valid.has(0)).is_true()  # swapping is fine
	hub._on_slot(RunTeam.Place.BOARD, config.front_size)
	assert_object(run.team.board.slots[config.front_size]).is_null()
	assert_str(hub._message.text).contains("Team full: 4 of 4")


func test_the_hub_says_why_a_fight_without_a_front_row_cannot_start() -> void:
	var run := _squad_run()
	for node in run.available_nodes():
		node.kind = RunNode.Kind.EASY_FIGHT
	var hub := await _hub(run)
	run.move_hero(RunTeam.Place.BOARD, 0, RunTeam.Place.BENCH, 5)
	hub._after_change()
	hub._on_node_chosen(run.available_nodes()[0].id)
	assert_bool(run.is_open()).is_false()
	assert_str(hub._message.text).contains("front row")


func test_the_board_and_the_panel_fit_the_screen() -> void:
	for window: Vector2 in [Vector2(1920, 1080), Vector2(1280, 720)]:  # tune-ok: the two checked sizes
		var run := _squad_run(true)
		run.level = run.max_level()
		for i in run.team.board.slots.size():
			run.team.board.slots[i] = OwnedHero.make(config.roster[i])
		for i in run.team.bench.slots.size():
			run.team.bench.slots[i] = OwnedHero.make(config.roster[i])
		var by_name := config.roster.duplicate()  # the longest names side by side, the widest tags there can be
		by_name.sort_custom(func(a: CharacterData, b: CharacterData) -> bool: return a.display_name.length() > b.display_name.length())
		for i in run.team.board.front_size:
			run.team.board.slots[i] = OwnedHero.make(by_name[i])
		RunSession.state = run
		var view: SubViewport = auto_free(SubViewport.new())
		var base := Vector2(1920, 1080)  # tune-ok: the design size
		view.size = Vector2i(window / minf(window.x / base.x, window.y / base.y))
		add_child(view)
		var hub: RunTeamHub = load(HUB).instantiate()
		view.add_child(hub)
		await _frames(6)
		_check_layout(hub, run, "%dx%d" % [window.x, window.y])
		# Then the longest name of any hero in content/, sold in the run or not, and one far past any real name: all the
		# same run hero under that name, so the faces stay the same.
		var longest := ""
		for hero: CharacterData in registry.all_of(&"CharacterData"):
			if hero.display_name.length() > longest.length():
				longest = hero.display_name
		for text: String in [longest, "W".repeat(40)]:  # tune-ok: far past any real name
			var renamed: CharacterData = config.roster[0].duplicate()
			renamed.display_name = text
			for i in run.team.board.slots.size():
				run.team.board.slots[i] = OwnedHero.make(renamed)
			hub._board.refresh()
			await _frames(6)
			_check_layout(hub, run, "%dx%d %s" % [window.x, window.y, text])


func _check_layout(hub: RunTeamHub, run: RunState, at: String) -> void:
	var screen := Rect2(Vector2.ZERO, hub.get_viewport_rect().size)
	var board: HubBoardView = hub._board
	var area := board.get_global_rect().grow(1.0)
	var tags: Array[Rect2] = []
	var heads: Array[Rect2] = []
	for i in run.team.board.slots.size():
		var head := board.head_rect(i)
		head.position += board.get_global_rect().position
		assert_bool(area.encloses(head)).override_failure_message("%s head %d %s in %s" % [at, i, head, area]).is_true()
		heads.append(head)
	for i in run.team.board.slots.size():
		var tag := (board.find_child("Tag_%d" % i, true, false) as Control).get_global_rect()
		assert_bool(area.encloses(tag)).override_failure_message("%s tag %d %s" % [at, i, tag]).is_true()
		for other in tags:
			assert_bool(other.intersects(tag)).override_failure_message("%s tag %d on a tag" % [at, i]).is_false()
		for j in heads.size():
			assert_bool(heads[j].intersects(tag)).override_failure_message("%s tag %d on head %d" % [at, i, j]).is_false()
		tags.append(tag)
	var panel := _control(hub, "HeroPanel")
	var rect := panel.get_global_rect()
	assert_bool(screen.grow(1.0).encloses(rect)).is_true()
	var cfg := Content.registry.hub_presentation()
	for control: Control in panel.find_children("*", "Control", true, false):
		if not (control is Label or control is TextureRect) or control.is_queued_for_deletion():
			continue
		var inner := control.get_global_rect()
		var left := rect.position.x + cfg.panel_slant * (rect.size.y / 2.0 - (inner.position.y - rect.position.y))
		var right := rect.end.x + cfg.panel_slant * (rect.size.y / 2.0 - (inner.end.y - rect.position.y)) - cfg.panel_slant * rect.size.y / 2.0
		assert_bool(inner.position.x >= left and inner.end.x <= right + 1.0).override_failure_message("%s panel %s outside %s..%s" % [at, inner, left, right]).is_true()
	# The shape is drawn inside the panel's rect, so the Sell button only has to stay out of the rect.
	assert_bool(_control(hub, "Sell").get_global_rect().intersects(rect)).override_failure_message("%s Sell under the panel" % at).is_false()
	assert_bool(screen.grow(1.0).encloses(_control(hub, "Bench_%d" % (run.team.bench.slots.size() - 1)).get_global_rect())).is_true()


func test_the_panel_goes_back_to_the_picked_hero_and_says_so() -> void:
	var run := _squad_run(true)
	var hub := await _hub(run)
	hub._select(RunTeam.Place.BOARD, 0)
	hub._refresh()
	hub._look(RunTeam.Place.BOARD, 1)
	assert_str((hub.find_child("PickState", true, false) as Label).text).contains("Looking only")
	hub._look(RunTeam.Place.BOARD, -1)
	assert_str((hub.find_child("PickState", true, false) as Label).text).is_equal("Picked up")


# --- selling ---

func test_a_hero_dropped_on_the_shop_is_only_sold_after_a_yes() -> void:
	var run := _squad_run()
	var hub := await _hub(run)
	var hero := run.team.bench.slots[0]
	var gold := run.gold
	await _drag(_middle(_control(hub, "Bench_0")), _middle(_control(hub, "ShopButton")))
	await _frames(3)
	assert_object(hub._sell_modal).is_not_null()
	assert_str((_control(hub, "ShopButton") as Button).text).is_equal("Shop")
	assert_object(run.team.bench.slots[0]).is_same(hero)
	assert_str(str(get_viewport().gui_get_focus_owner().name)).is_equal("Close")  # Keep has the highlight
	_key(KEY_ENTER)
	await _frames(3)
	assert_object(hub._sell_modal).is_null()
	assert_object(run.team.bench.slots[0]).is_same(hero)
	assert_int(run.gold).is_equal(gold)
	await _drag(_middle(_control(hub, "Bench_0")), _middle(_control(hub, "ShopButton")))
	await _frames(3)
	(_control(hub, "ConfirmSell") as Button).pressed.emit()
	await _frames(3)
	assert_object(run.team.bench.slots[0]).is_null()
	assert_int(run.gold).is_equal(gold + run.sell_value(hero))


func test_the_sell_key_does_nothing_while_a_hero_is_being_dragged() -> void:
	var run := _squad_run()
	var hub := await _hub(run)
	var hero := run.team.bench.slots[0]
	var gold := run.gold
	var from := _middle(_control(hub, "Bench_0"))
	_mouse(from, true)
	for step in 3:
		var event := InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.relative = Vector2(0, -20)
		event.position = from + event.relative * (step + 1)
		event.global_position = event.position
		get_viewport().push_input(event, true)
	assert_bool(get_viewport().gui_is_dragging()).is_true()
	_key(KEY_BACKSPACE)
	await _frames(3)
	assert_object(hub._sell_modal).is_null()
	_mouse(Vector2(2, 2), false)
	await _frames(3)
	assert_object(hub._sell_modal).is_null()
	hub._on_sell()  # nothing is picked any more: a late yes sells nothing
	assert_object(run.team.bench.slots[0]).is_same(hero)
	assert_int(run.gold).is_equal(gold)


func test_the_sell_key_asks_and_only_a_second_other_press_sells() -> void:
	for on_pad: bool in [false, true]:
		var run := _squad_run(true)
		var hub := await _hub(run)
		var ask := func() -> void: _pad(JOY_BUTTON_X) if on_pad else _key(KEY_BACKSPACE)
		var hero := run.team.board.slots[1]
		var gold := run.gold
		_control(hub, "Tile_1").grab_focus()
		ask.call()
		await _frames(3)
		assert_object(hub._sell_modal).is_not_null()
		ask.call()  # the same key again does nothing
		await _frames(3)
		assert_object(run.team.board.slots[1]).is_same(hero)
		if on_pad:
			_pad(JOY_BUTTON_B)
		else:
			_key(KEY_ESCAPE)
		await _frames(3)
		assert_object(hub._sell_modal).is_null()
		assert_str(str(get_viewport().gui_get_focus_owner().name)).is_equal("Tile_1")
		ask.call()
		await _frames(3)
		_key(KEY_RIGHT)
		assert_str(str(get_viewport().gui_get_focus_owner().name)).is_equal("ConfirmSell")
		if on_pad:
			_pad(JOY_BUTTON_A)
		else:
			_key(KEY_ENTER)
		await _frames(3)
		assert_object(run.team.board.slots[1]).is_null()
		assert_int(run.gold).is_equal(gold + run.sell_value(hero))
		hub.queue_free()
		await _frames()


func test_the_last_hero_and_an_empty_place_are_never_offered_for_sale() -> void:
	var run := _squad_run()
	run.team.bench.slots[0] = null
	var hub := await _hub(run)
	for spot in ["Tile_0", "Bench_0"]:
		_control(hub, spot).grab_focus()
		_key(KEY_BACKSPACE)
		await _frames(3)
		assert_object(hub._sell_modal).is_null()
	assert_int(run.all_heroes().size()).is_equal(1)


func test_a_message_covers_no_name_tag_and_no_button() -> void:
	var run := _squad_run(true)
	for i in run.team.board.slots.size():
		run.team.board.slots[i] = OwnedHero.make(config.roster[i])
	var hub := await _hub(run)
	for text in ["Merged! Raiden Mei is now ●●●●", RunTeamHub.CANNOT_GO, "Sold for 27 gold"]:
		hub._flash(text)
		await _frames()
		var over := hub._message.get_global_rect()
		for i in run.team.board.slots.size():
			var tag := (hub._board.find_child("Tag_%d" % i, true, false) as Control).get_global_rect()
			assert_bool(over.intersects(tag)).override_failure_message("%s on tag %d" % [text, i]).is_false()
		assert_bool(over.intersects(_control(hub, "Sell").get_global_rect())).override_failure_message(text).is_false()
		assert_bool(over.intersects(_control(hub, "Bench_0").get_global_rect().grow(-2.0))).override_failure_message("%s %s" % [text, over]).is_false()


func test_a_very_long_name_tag_shrinks_ends_in_dots_and_stays_in_its_tile() -> void:
	var run := _squad_run(true)
	var renamed: CharacterData = config.roster[0].duplicate()
	renamed.display_name = "W".repeat(40)  # tune-ok: far past any real name
	for i in run.team.board.slots.size():
		run.team.board.slots[i] = OwnedHero.make(renamed)
	var hub := await _hub(run)
	var board: HubBoardView = hub._board
	var cfg := Content.registry.hub_presentation()
	var step := Vector3.RIGHT * (cfg.tile_size + cfg.tile_gap) / 2.0
	for i in run.team.board.slots.size():
		var tag := board.find_child("Tag_%d" % i, true, false) as Control
		var title: Label = tag.get_meta("title")
		var size := title.get_theme_font_size("font_size")
		assert_int(size).override_failure_message("tag %d letters did not shrink" % i).is_less(cfg.tag_font_size)
		assert_int(title.text_overrun_behavior).is_equal(TextServer.OVERRUN_TRIM_ELLIPSIS)  # the "…"
		var full := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		assert_float(title.size.x).override_failure_message("tag %d name is not cut" % i).is_less(full)
		# The tile's own room: from halfway to the tile on the left to halfway to the one on the right.
		var at := board._tile_pos[i] + Vector3(0.0, 0.0, cfg.tile_depth / 2.0 + cfg.tag_front_offset)
		if run.team.board.zone_of(i) == Board.Zone.FRONT:
			at = board._tile_pos[i] + Vector3.UP * board._views[i]["top"]
		var left := board._camera.unproject_position(at - step).x
		var right := board._camera.unproject_position(at + step).x
		assert_bool(tag.position.x >= left - 1.0 and tag.position.x + tag.size.x <= right + 1.0).override_failure_message(
				"tag %d %s..%s outside %s..%s" % [i, tag.position.x, tag.position.x + tag.size.x, left, right]).is_true()
