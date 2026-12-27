extends GdUnitTestSuite
## The HUD scene (BattleHud): hide_all() hides every HUD element in one call, show_all() brings
## back exactly the ones that were showing.

const BATTLE_SCENE := "res://game/battle/battle.tscn"


func _controls(node: Node, into: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control:
			into.append(child)
		_controls(child, into)


func test_hide_all_hides_every_hud_control_and_show_all_restores_them() -> void:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud: BattleHud = battle.hud
	var all: Array[Control] = []
	_controls(hud, all)
	assert_int(all.size()).is_greater(10)
	var showing: Array[Control] = []
	for control in all:
		if control.is_visible_in_tree():
			showing.append(control)
	assert_int(showing.size()).is_greater(5)
	hud.hide_all()
	for control in all:
		assert_bool(control.is_visible_in_tree()).is_false()
	hud.show_all()
	for control in all:
		assert_bool(control.is_visible_in_tree()).is_equal(showing.has(control))


func test_battle_hide_hud_hides_the_rest_and_show_hud_restores_the_prior_state() -> void:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	await get_tree().process_frame
	# A boss bar, a clock label, a name tag; one element hidden on purpose stays hidden.
	var boss := BossHud.new()
	battle.get_node("HUD/Root").add_child(boss)
	battle._boss_hud = boss
	battle._on_clock_changed()
	battle._clock_label.visible = true
	var tag := Label.new()
	battle._status_layer.add_child(tag)
	battle._wave_label.visible = true
	battle._support_column.visible = true
	battle._support_buff_label.visible = false  # hidden on purpose (no support skills)
	battle._move_total_label.visible = true
	var elements: Array[CanvasItem] = [battle._wave_label, battle._support_column,
		battle._status_layer, tag, boss, battle._clock_label]
	for e in elements:
		assert_bool(e.is_visible_in_tree()).is_true()
	battle.hide_hud()
	for e in elements:
		assert_bool(e.is_visible_in_tree()).is_false()
	assert_bool(battle._support_buff_label.is_visible_in_tree()).is_false()
	assert_bool(battle.hud.is_visible_in_tree()).is_false()
	assert_bool(battle._move_total_label.is_visible_in_tree()).is_true()  # the total stays up in ultimates
	battle.show_hud()
	for e in elements:
		assert_bool(e.is_visible_in_tree()).is_true()
	assert_bool(battle._support_buff_label.visible).is_false()
	assert_bool(battle.hud.is_visible_in_tree()).is_true()


func test_the_aimed_ultimates_button_is_on_screen() -> void:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud: BattleHud = battle.hud
	var move := MoveData.new()
	move.display_name = "Ultimate"
	hud.show_aim(move, battle.sim.party[0])
	await get_tree().process_frame
	assert_bool(hud.get_global_rect().encloses(hud._aim_button.get_global_rect())).is_true()


func test_weakness_row_lights_what_the_move_matches_and_a_missing_icon_still_shows() -> void:
	var hud: HudConfig = (load("res://content/presentation/battle_presentation.tres") as BattlePresentationConfig).hud
	var row: WeaknessRow = auto_free(WeaknessRow.new())
	add_child(row)
	row.setup(hud, [&"fire", &"no_such_element"] as Array[StringName])
	assert_int(row.get_child_count()).is_equal(2)  # no picture: AttributeBadge draws the letter diamond
	row.set_match(true, [&"fire"] as Array[StringName])
	var lit: WeaknessRow.Mark = row.get_child(0)
	var other: WeaknessRow.Mark = row.get_child(1)
	assert_float(lit.custom_minimum_size.x).is_equal(hud.weakness_match_size)
	assert_float(other.modulate.a).is_equal_approx(hud.weakness_dim_alpha, 0.001)
	row.set_match(false)
	assert_float(lit.custom_minimum_size.x).is_equal(hud.weakness_icon_size)
	assert_float(other.modulate.a).is_equal(1.0)


func test_advantage_arrow_shows_only_away_from_one() -> void:
	var hud: HudConfig = (load("res://content/presentation/battle_presentation.tres") as BattlePresentationConfig).hud
	var arrow: AdvantageArrow = auto_free(AdvantageArrow.new())
	add_child(arrow)
	arrow.setup(hud)
	arrow.set_value(1.0)
	assert_bool(arrow.visible).is_false()
	arrow.set_value(2.0)
	assert_bool(arrow.visible).is_true()
	assert_str(arrow.text()).is_equal("x2")
	arrow.set_value(0.5)
	assert_str(arrow.text()).is_equal("x0.5")


func test_compact_mode_follows_the_window_height_both_ways() -> void:
	var old_size := get_window().size
	get_window().size = Vector2i(1280, 720)  # tune-ok
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	battle.autoplay_time_scale = 60.0  # tune-ok
	add_child(battle)
	auto_free(battle)
	await _until(func() -> bool: return battle._choosing)
	var config: HudConfig = (load("res://content/presentation/battle_presentation.tres") as BattlePresentationConfig).hud
	var strip := battle.hud.find_child("KeyStrip", true, false) as Control
	var small := HudKit.label(config, "small", config.min_font_size)
	battle.hud.add_child(small)
	assert_float(strip.modulate.a).is_equal(1.0)
	get_window().size = Vector2i(960, 540)  # tune-ok
	await get_tree().process_frame
	assert_float(strip.modulate.a).is_equal(0.0)
	assert_int(small.get_theme_font_size("font_size")).is_equal(config.compact_min_font_size)
	var late := HudKit.label(config, "built while compact", config.min_font_size)
	battle.hud.add_child(late)
	assert_int(late.get_theme_font_size("font_size")).is_equal(config.compact_min_font_size)
	var waits := get_tree().get_nodes_in_group(CompactHud.HIDE_GROUP).filter(func(n: Node) -> bool: return n.get_parent() is TurnEntry)
	assert_int(waits.size()).is_greater(1)
	for wait: Control in waits:
		assert_float(wait.modulate.a).is_equal(0.0)
	get_window().size = Vector2i(1280, 720)  # tune-ok
	await get_tree().process_frame
	assert_float(strip.modulate.a).is_equal(1.0)
	assert_int(small.get_theme_font_size("font_size")).is_equal(config.min_font_size)
	assert_int(late.get_theme_font_size("font_size")).is_equal(config.min_font_size)
	get_window().size = old_size


func test_the_moves_name_leaves_with_its_move_and_a_wave_banner_stays() -> void:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	battle.autoplay_time_scale = 60.0  # tune-ok
	add_child(battle)
	auto_free(battle)
	var banner := battle.get_node("%Banner") as Label
	await _until(func() -> bool: return battle._choosing)
	var move_name: String = battle._selected_skill.display_name
	battle._confirm_selected()
	await _until(func() -> bool: return banner.visible and banner.text == move_name)
	assert_bool(banner.visible and banner.text == move_name).is_true()
	await _until(func() -> bool: return battle._choosing and not banner.visible)
	assert_bool(banner.visible).is_false()
	battle._show_banner("Wave 2", true)
	battle._end_move_banner()
	await get_tree().create_timer(1.0).timeout  # tune-ok
	assert_bool(banner.visible).is_true()
	Engine.time_scale = 1.0


func _until(condition: Callable) -> void:
	var deadline := Time.get_ticks_msec() + 30000  # tune-ok
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
