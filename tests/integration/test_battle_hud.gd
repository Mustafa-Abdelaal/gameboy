extends GdUnitTestSuite
## The HUD scene (BattleHud): hide_all() hides every HUD element in one call, show_all() brings
## back exactly the ones that were showing.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const F := preload("res://tests/helpers/combat_fixtures.gd")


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


func _battle() -> Node3D:
	BattleHud.last_device = -1
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	await get_tree().process_frame
	return battle


func test_quiet_moves_the_cards_and_turn_list_aside_and_brings_them_home() -> void:
	var battle: Node3D = await _battle()
	var hud: BattleHud = battle.hud
	var config: HudConfig = battle._hud
	var card_top := hud._cards_column.offset_top
	var rail_left := hud._turn_rail.offset_left
	hud.set_quiet(BattleHud.Quiet.MOVE, true)
	assert_float(hud._cards_column.offset_top).is_equal_approx(card_top + config.quiet_card_drop, 0.01)
	assert_float(hud._turn_rail.offset_left).is_equal_approx(rail_left - config.quiet_rail_shift, 0.01)
	assert_float(hud._cards_column.modulate.a).is_equal_approx(config.quiet_alpha, 0.01)
	assert_float(battle._wave_label.modulate.a).is_equal(0.0)
	hud.set_quiet(BattleHud.Quiet.ULTIMATE, true)
	assert_float(hud._cards_column.modulate.a).is_equal(0.0)
	assert_float(hud._cards_column.offset_top).is_equal_approx(card_top + config.quiet_card_drop, 0.01)
	hud.set_quiet(BattleHud.Quiet.NONE, true)
	assert_float(hud._cards_column.offset_top).is_equal_approx(card_top, 0.01)
	assert_float(hud._turn_rail.offset_left).is_equal_approx(rail_left, 0.01)
	assert_float(hud._cards_column.modulate.a).is_equal(1.0)
	assert_float(battle._wave_label.modulate.a).is_equal(1.0)


func test_a_quiet_hero_card_still_takes_the_click_for_its_ultimate() -> void:
	var battle: Node3D = await _battle()
	var hud: BattleHud = battle.hud
	hud.set_quiet(BattleHud.Quiet.MOVE, true)
	await get_tree().process_frame
	var card: HeroCard = hud._cards.values()[0]
	assert_bool(card.is_visible_in_tree()).is_true()
	assert_int(card.mouse_filter).is_not_equal(Control.MOUSE_FILTER_IGNORE)
	monitor_signals(card, false)
	var at := card.get_global_rect().get_center()
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		click.global_position = at
		card.get_viewport().push_input(click, true)
		await get_tree().process_frame
	await assert_signal(card).is_emitted("pressed")


func test_the_keys_on_screen_follow_the_device_used_last() -> void:
	var battle: Node3D = await _battle()
	var hud: BattleHud = battle.hud
	var config: HudConfig = battle._hud
	var hero: Combatant = hud._front[0]
	assert_str(hud.ult_hotkey(hero)).is_equal(config.ult_hotkeys[hero.slot])
	assert_str(hud._action_buttons[0]._badge.text).is_equal(config.action_hotkeys[0])
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	hud._input(pad)
	assert_str(hud.ult_hotkey(hero)).is_equal(ControlsTable.PAD_NAMES[config.ult_pad_buttons[hero.slot]])
	assert_str(hud._action_buttons[0]._badge.text).is_equal(ControlsTable.PAD_NAMES[config.action_pad_buttons[0]])
	assert_str(hud._pad_key(config.cast_hotkey)).is_equal("A")
	var key := InputEventKey.new()
	key.keycode = KEY_Q
	key.pressed = true
	hud._input(key)
	assert_str(hud._action_buttons[0]._badge.text).is_equal(config.action_hotkeys[0])
	BattleHud.last_device = -1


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


## The units of the turn list from top to bottom, without the extra entries of ultimates.
func _listed_turns(hud: BattleHud) -> Array:
	var entries: Array = hud._turn_rail._entries.values().filter(func(e: TurnEntry) -> bool: return not e.is_ult)
	entries.sort_custom(func(a: TurnEntry, b: TurnEntry) -> bool: return a.position.y < b.position.y)
	return entries.map(func(e: TurnEntry) -> Combatant: return e.unit)


## An ultimate ends no turn, so nothing but the end of its playback brings the list up to date after it slows somebody.
func test_the_turn_list_follows_the_rules_after_a_speed_change() -> void:
	var battle: Node3D = await _battle()
	Engine.time_scale = 60.0  # tune-ok
	await _until(func() -> bool: return battle._choosing)
	var hero: Combatant = battle.sim.current_actor()
	var slow := StatChangeEffect.new()
	slow.id = &"test_slow"
	slow.stat = StatChangeEffect.Stat.SPEED
	slow.share = -0.9  # tune-ok: far enough to change the order
	slow.duration = 3  # tune-ok
	slow.target = EffectData.Target.ALL_ENEMIES
	slow.timing = EffectData.Timing.ONCE
	var ult := F.damage_move(&"test_slow_ult", MoveData.Kind.ULTIMATE, 0, 0, 0, true, 0.01)
	ult.effects.append(slow)
	var moves := hero.moves.duplicate()
	moves[moves.find(hero.move_of_kind(MoveData.Kind.ULTIMATE))] = ult
	hero.moves = moves
	for unit: Combatant in battle.sim.enemies:
		unit.max_hp = 10000000  # tune-ok: the wave goes on
		unit.hp = unit.max_hp
	var count: int = battle.config.turn_preview_count
	var before: Array = battle.sim.preview_turns(count)
	await _until(func() -> bool: return _listed_turns(battle.hud) == before)
	assert_array(_listed_turns(battle.hud)).is_equal(before)

	var target: Combatant = battle.sim.valid_targets_for(hero, ult)[0]
	assert_bool(battle.sim.queue_ultimate(hero, target)).is_true()
	battle._choosing = false
	battle._play(battle.sim.resolve_all())
	await _until(func() -> bool: return battle._choosing)
	var after: Array = battle.sim.preview_turns(count)
	assert_array(after).is_not_equal(before)
	await _until(func() -> bool: return _listed_turns(battle.hud) == after)
	assert_array(_listed_turns(battle.hud)).is_equal(after)
	Engine.time_scale = 1.0


func _until(condition: Callable) -> void:
	var deadline := Time.get_ticks_msec() + 30000  # tune-ok
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


## A run may put ten heroes in the back row: their cards and the supporter beside them stop before the Swap button.
func test_ten_back_row_cards_and_a_supporter_end_before_the_swap_button() -> void:
	var battle: Node3D = await _battle()
	await get_tree().process_frame
	var hud: BattleHud = battle.hud
	var back: Array[Combatant] = []
	for i in 10:  # tune-ok: the places in the back row
		back.append(Combatant.from_character(battle.sim.party[0].data, i, true))
	for old in hud._back_cards_box.get_children():  # the cards of the battle's own back row
		old.free()
	hud.build_cards(battle.sim.party, back)
	await get_tree().process_frame
	await get_tree().process_frame
	var cfg: BattlePresentationConfig = battle.config
	var swap := hud.find_child("SwapButton", true, false) as Control
	var end := hud.back_row_end(back.size()).x
	assert_float((hud._cards[back[-1].key] as Control).get_global_rect().end.x).is_less_equal(end)
	assert_float(end + cfg.support_icon_size).is_less_equal(swap.get_global_rect().position.x)
	assert_float(hud.back_card_width(4)).is_equal(cfg.back_card_size.x)
