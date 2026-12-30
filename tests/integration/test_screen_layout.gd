extends GdUnitTestSuite
## Every screen scales with the window: at each window size below, every visible button and line of
## text is fully inside it. The project stretches a 1920x1080 design with "expand", so a window of
## any size shows a canvas of at least that size; each screen is laid out in a viewport of that canvas.

const BASE := Vector2(1920, 1080)
const WINDOWS: Array[Vector2] = [Vector2(640, 360), Vector2(960, 540), Vector2(1024, 768), Vector2(1280, 720),
		Vector2(1920, 1080), Vector2(2560, 1080), Vector2(800, 900)]  # tune-ok
const SLACK := 1.5  # tune-ok: pixels of rounding
const SAVE := "user://test_layout_tmp.cfg"

var _problems: PackedStringArray = []


func before_test() -> void:
	SaveStore.path_override = SAVE
	SaveStore.save_run({})  # so the menu shows its Continue button
	_problems.clear()


func after_test() -> void:
	SaveStore.delete_run()
	SaveStore.delete_profile()
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.clear()
	RunSetup.squad = [] as Array[CharacterData]
	RunSetup.back_row = [] as Array[CharacterData]
	RunSetup.support = [] as Array[CharacterData]
	RunSetup.rehearse_hero = &""
	RunSetup.fixed_encounter = &""  # team select sets these two
	RunSetup.picked_squad = false
	Engine.time_scale = 1.0


func test_the_project_scales_the_screens_with_the_window() -> void:
	assert_str(ProjectSettings.get_setting("display/window/stretch/mode")).is_equal("canvas_items")
	assert_str(ProjectSettings.get_setting("display/window/stretch/aspect")).is_equal("expand")
	assert_vector(Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height"))).is_equal(BASE)


func test_menus_fit_every_window(timeout := 600000) -> void:  # tune-ok
	for path in ["res://game/main/main_menu.tscn", "res://game/main/options.tscn",
			"res://game/animation_ui/animation_grid.tscn"]:
		await _screen(path, load(path).instantiate())
	_pick_squad()
	await _screen("team select", load("res://game/main/team_select.tscn").instantiate())
	var gallery: Control = load("res://game/gallery/gallery.tscn").instantiate()
	var viewport := _viewport(gallery)
	await _check("gallery heroes", viewport)
	gallery.open_page()
	for part in HeroPage.PART_NAMES.size():
		gallery._page.set_part(part)
		await _check("gallery page " + HeroPage.PART_NAMES[part], viewport)
	gallery.close_page()
	gallery._show_tab(true)
	await _check("gallery weapons", viewport)
	viewport.queue_free()
	AssignScreen.pending_character = &"welt"
	await _screen("assign screen", load(AssignScreen.SCENE).instantiate())
	_report()


func test_look_picker_fits_every_window(timeout := 600000) -> void:  # tune-ok
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	var viewport := _viewport(holder)
	for hero in _heroes():
		if HeroLooks.has_choice(hero):
			LookPicker.open(holder, hero)
			break
	await _check("look picker", viewport)
	_report()


func test_run_screens_fit_every_window(timeout := 600000) -> void:  # tune-ok
	for path in [RunSession.DIFFICULTY_SCENE, RunSession.SQUAD_SCENE]:
		await _screen(path, load(path).instantiate())
	RunSession.start_demo(5)
	RunSession.give_demo_weapons()
	await _screen("item shop", load(RunSession.ITEM_SHOP_SCENE).instantiate())
	var hub: Control = load(RunSession.MAP_SCENE).instantiate()
	var viewport := _viewport(hub)
	await _check("hub", viewport)
	hub._open_shop()
	await _check("hub shop window", viewport)
	hub._close_shop()
	hub._open_weapons()
	await _check("hub weapon window", viewport)
	viewport.queue_free()
	await _screen("run over", load(RunSession.OVER_SCENE).instantiate())
	for node in RunSession.state.map.nodes:
		if node.kind == RunNode.Kind.REWARD:
			node.has_item_shop = true
			RunSession.state.current_node = node.id
			RunSession.state._node_open = true
			break
	await _screen("run reward", load(RunSession.REWARD_SCENE).instantiate())
	_report()


func test_battle_screens_fit_every_window(timeout := 600000) -> void:  # tune-ok
	_pick_squad()
	var battle: Node3D = load("res://game/battle/battle.tscn").instantiate()
	battle.autoplay_actions = -1
	var viewport := _viewport(battle)
	var frames := 0
	while not battle._choosing and frames < 2000:  # tune-ok
		await get_tree().process_frame
		frames += 1
	assert_bool(battle._choosing).is_true()
	await _check("battle HUD", viewport)
	battle._pause_menu.visible = true
	await _check("pause", viewport)
	(battle._pause_menu.get_node("%PauseControlsButton") as Button).pressed.emit()
	await _check("pause controls", viewport)
	battle._pause_menu.get_node("ChoiceBox").answer(-1)
	(battle._pause_menu.get_node("%GiveUpButton") as Button).pressed.emit()
	await _check("give up question", viewport)
	battle._pause_menu.get_node("ChoiceBox").answer(-1)
	battle._pause_menu.visible = false
	battle._show_replacement_prompt()
	await _check("replacement prompt", viewport)
	battle._hide_replacement_prompt()
	battle._show_rewards()
	await _check("reward cards", viewport)
	battle._reward_screen.visible = false
	battle._show_defeat("Defeat")
	await get_tree().create_timer(0.5).timeout
	await _check("result screen", viewport)
	_report()


func _heroes() -> Array[CharacterData]:
	var out: Array[CharacterData] = []
	for res in Content.registry.all_of(&"CharacterData"):
		out.append(res as CharacterData)
	return out


## A full squad and back row, heroes with a choice of looks first (the most buttons).
func _pick_squad() -> void:
	var heroes := _heroes()
	heroes.sort_custom(func(a: CharacterData, b: CharacterData) -> bool:
		return int(HeroLooks.has_choice(a)) > int(HeroLooks.has_choice(b)))
	var endless := Content.registry.endless()
	RunSetup.squad = heroes.slice(0, endless.squad_size)
	RunSetup.back_row = heroes.slice(endless.squad_size, endless.squad_size + endless.back_row_size)


func _viewport(screen: Node) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(BASE)
	add_child(viewport)
	auto_free(viewport)
	viewport.add_child(screen)
	return viewport


func _screen(label: String, screen: Node) -> void:
	var viewport := _viewport(screen)
	await _check(label, viewport)
	viewport.queue_free()


func _check(label: String, viewport: SubViewport) -> void:
	for window in WINDOWS:
		var canvas := window / minf(window.x / BASE.x, window.y / BASE.y)
		viewport.size = Vector2i(canvas.round())
		Engine.time_scale = 20.0  # tune-ok: let the entry animations finish
		for i in 3:
			await get_tree().process_frame
		await get_tree().create_timer(2.0).timeout
		viewport.gui_release_focus()  # the focused button swells a little
		await get_tree().create_timer(1.0).timeout
		Engine.time_scale = 1.0
		for node in viewport.find_children("*", "Control", true, false):
			var control := node as Control
			if not control.is_visible_in_tree() or not (control is BaseButton or (control is Label and not control.text.is_empty())):
				continue
			var problem := _problem(control, Rect2(Vector2.ZERO, canvas))
			if not problem.is_empty():
				_problems.append("%s at %dx%d: %s '%s' %s" % [label, window.x, window.y, control.get_class(),
						String(control.get("text")).left(30).replace("\n", " "), problem])


func _rect(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)


## Empty when the control can be seen whole. Inside a scrolling list only the list itself has to be
## in the window, and the control must fit its width.
func _problem(control: Control, window: Rect2) -> String:
	var rect := _rect(control)
	var parent := control.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			var list := _rect(parent)
			if not window.grow(SLACK).encloses(list):
				return "is in a list that leaves the window: %s" % list
			if parent.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
				rect = Rect2(rect.position.x, list.position.y, rect.size.x, 0)
			return "" if list.grow(SLACK).encloses(rect) else "is wider than its list: %s in %s" % [rect, list]
		parent = parent.get_parent()
	if control is Label and control.get_line_count() > control.get_visible_line_count():
		return "has lines cut off"
	return "" if window.grow(SLACK).encloses(rect) else "is outside the window: %s in %s" % [rect, window.size]


func _report() -> void:
	var seen: Dictionary = {}
	var short := PackedStringArray()
	for line in _problems:  # one line per screen and size, with a count
		var key := line.get_slice(":", 0)
		if not seen.has(key):
			short.append(line)
		seen[key] = int(seen.get(key, 0)) + 1
	for i in short.size():
		print("LAYOUT %s (%d like this)" % [short[i], seen[short[i].get_slice(":", 0)]])
	assert_array(Array(_problems)).override_failure_message("\n".join(short.slice(0, 25))).is_empty()
