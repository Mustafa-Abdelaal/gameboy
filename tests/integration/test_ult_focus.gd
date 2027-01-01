extends GdUnitTestSuite
## A hero's ultimate used out of turn takes the view (card, camera, stage) and an extra entry on top of
## the turn list; afterwards, or on cancel, both return to the unit whose turn it is. A back-row hero takes the
## view for every move it makes. A stunned hero's card never says "ultimate ready".

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TIMEOUT_MS := 30000  # tune-ok
const FAST := 30.0  # tune-ok


func before_test() -> void:
	RunSetup.picked_squad = false


func after_test() -> void:
	Engine.time_scale = 1.0


func _wait_until(condition: Callable) -> void:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			fail("timed out")
			return
		await get_tree().process_frame


## A battle at the player's first choice. Enemies cannot die, so no ultimate ends the wave.
func _battle() -> Node3D:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = 0
	battle.autoplay_time_scale = FAST
	add_child(battle)
	auto_free(battle)
	await _wait_until(func() -> bool: return battle._choosing)
	battle._set_fast(true)
	for enemy: Combatant in battle.sim.enemies:
		enemy.max_hp = 1000000  # tune-ok
		enemy.hp = enemy.max_hp
	return battle


func _fill(battle: Node3D, hero: Combatant) -> void:
	hero.energy = hero.max_energy
	battle.hud.set_card_energy(hero, hero.max_energy)


func _others(battle: Node3D) -> Array[Combatant]:
	var result: Array[Combatant] = []
	for unit: Combatant in battle.sim.party:
		if unit != battle.sim.current_actor():
			result.append(unit)
	return result


func _ult_tokens(battle: Node3D) -> Array:
	return battle.hud._turn_rail._entries.keys().filter(func(t: String) -> bool: return t.begins_with("ult:"))


func _assert_focus(battle: Node3D, hero: Combatant) -> void:
	assert_object(battle._stage_actor).is_same(hero)
	assert_bool(battle.views[hero.key].visible).is_true()
	assert_bool(battle.hud._cards[hero.key]._active).is_true()


func test_another_heros_ultimate_takes_the_view_and_gives_it_back() -> void:
	var battle: Node3D = await _battle()
	var actor: Combatant = battle.sim.current_actor()
	var hero := _others(battle)[0]
	_fill(battle, hero)
	battle._on_card_pressed(hero)
	_assert_focus(battle, hero)
	assert_object(battle._director.ult_focus).is_same(hero)
	assert_bool(battle.views[actor.key].visible).is_false()
	assert_array(_ult_tokens(battle)).contains_exactly(["ult:%s" % hero.key])
	battle._confirm_selected()
	assert_array(_ult_tokens(battle)).contains_exactly(["ult:%s" % hero.key])  # still there while it plays
	await _wait_until(func() -> bool: return battle._choosing and battle._ult_focus == null)
	_assert_focus(battle, actor)
	assert_array(_ult_tokens(battle)).is_empty()
	assert_object(battle._director.ult_focus).is_null()


func test_cancel_undoes_the_focus() -> void:
	var battle: Node3D = await _battle()
	var actor: Combatant = battle.sim.current_actor()
	var hero := _others(battle)[0]
	_fill(battle, hero)
	battle._on_card_pressed(hero)
	assert_bool(battle._take_back()).is_true()
	_assert_focus(battle, actor)
	assert_bool(battle.views[hero.key].visible).is_false()
	assert_array(_ult_tokens(battle)).is_empty()
	assert_int(hero.energy).is_equal(hero.max_energy)


func test_ultimate_on_an_enemys_turn() -> void:
	var battle: Node3D = await _battle()
	var enemy: Combatant = battle.sim.living(battle.sim.enemies)[0]
	var hero: Combatant = battle.sim.party[0]
	battle._choosing = false
	battle.sim._current = enemy
	var turn := BattleEvent.new(BattleEvent.Type.TURN_STARTED)
	turn.source = enemy
	await battle._present(turn)
	_fill(battle, hero)
	battle._on_card_pressed(hero)
	assert_array(_ult_tokens(battle)).contains_exactly(["ult:%s" % hero.key])  # at once, before it is aimed
	assert_bool(battle._fire_queued()).is_true()
	_assert_focus(battle, hero)
	battle._confirm_selected()
	await _wait_until(func() -> bool: return battle._ult_focus == null)
	assert_object(battle._stage_actor).is_same(enemy)
	assert_array(_ult_tokens(battle)).is_empty()


func test_two_waiting_ultimates_stand_in_order() -> void:
	var battle: Node3D = await _battle()
	var actor: Combatant = battle.sim.current_actor()
	var first := _others(battle)[0]
	var second := _others(battle)[1]
	_fill(battle, first)
	_fill(battle, second)
	battle._on_card_pressed(first)
	battle._on_card_pressed(second)
	_assert_focus(battle, first)
	var rail: TurnRail = battle.hud._turn_rail
	var top: TurnEntry = rail._entries["ult:%s" % first.key]
	var under: TurnEntry = rail._entries["ult:%s" % second.key]
	var turn: TurnEntry = rail._entries["%s#0" % actor.key]
	await _wait_until(func() -> bool: return top.position.y < under.position.y and under.position.y < turn.position.y)
	assert_bool(turn.is_current).is_false()
	battle._confirm_selected()
	await _wait_until(func() -> bool: return battle._aiming == second)
	_assert_focus(battle, second)
	assert_array(_ult_tokens(battle)).contains_exactly(["ult:%s" % second.key])
	battle._confirm_selected()
	await _wait_until(func() -> bool: return battle._choosing and battle._ult_focus == null)
	_assert_focus(battle, actor)
	assert_array(_ult_tokens(battle)).is_empty()


func test_a_back_row_hero_comes_into_view_for_its_own_move() -> void:
	var battle: Node3D = await _battle()
	var hero: Combatant = battle.sim.back_row[0]
	hero.energy = 0
	battle._choosing = false
	battle.sim._current = hero
	battle._play(battle.sim.run_enemy_turn())
	await _wait_until(func() -> bool: return battle._ult_focus == hero)
	_assert_focus(battle, hero)
	assert_array(_ult_tokens(battle)).is_empty()  # a light or heavy is no extra entry
	await _wait_until(func() -> bool: return battle._choosing and battle._ult_focus == null)
	assert_bool(battle.views[hero.key].visible).is_false()


func test_a_back_row_ultimate_plays_by_itself_and_gives_the_view_back() -> void:
	var battle: Node3D = await _battle()
	var hero: Combatant = battle.sim.back_row[0]
	_fill(battle, hero)
	battle._on_card_pressed(hero)
	assert_object(battle._ult_focus).is_null()  # a click does nothing: the computer plays the back row
	var move: MoveData = battle.sim.usable_actions()[0]
	battle._play(battle.sim.perform(move, battle.sim.valid_targets(move)[0]))
	await _wait_until(func() -> bool: return battle._ult_focus == hero)
	_assert_focus(battle, hero)
	assert_array(_ult_tokens(battle)).contains_exactly(["ult:%s" % hero.key])
	await _wait_until(func() -> bool: return battle._choosing and battle._ult_focus == null)
	assert_bool(battle.views[hero.key].visible).is_false()
	assert_array(_ult_tokens(battle)).is_empty()


func test_the_mark_shows_after_a_small_window_hid_the_label() -> void:
	var battle: Node3D = await _battle()
	var entry: TurnEntry = battle.hud._turn_rail._entries["%s#0" % battle.sim.current_actor().key]
	entry._wait.modulate.a = 0.0  # as CompactHud leaves it
	entry.mark_ultimate()
	assert_float(entry._wait.modulate.a).is_equal(1.0)  # tune-ok


func test_a_hero_who_fell_while_waiting_has_no_entry() -> void:
	var battle: Node3D = await _battle()
	var first := _others(battle)[0]
	var second := _others(battle)[1]
	_fill(battle, first)
	_fill(battle, second)
	battle._on_card_pressed(first)
	battle._on_card_pressed(second)
	second.hp = 0
	battle._show_turn_strip()
	assert_array(_ult_tokens(battle)).contains_exactly(["ult:%s" % first.key])


func test_a_stunned_heros_ultimate_button_goes_dark_until_the_stun_ends() -> void:
	var battle: Node3D = await _battle()
	var hero := _others(battle)[0]
	_fill(battle, hero)
	assert_bool(battle.hud.ult_ready(hero)).is_true()
	var stun := StunEffect.new()
	stun.id = &"stun"
	stun.duration = 1
	var status := ActiveStatus.new(stun, battle.sim.enemies[0], 0)
	hero.statuses.append(status)
	battle.hud.card_status_event(hero, _status_event(BattleEvent.Type.STATUS_APPLIED, hero, status))
	assert_bool(battle.hud.ult_ready(hero)).is_false()
	assert_bool(battle.sim.can_ultimate(hero)).is_false()
	hero.statuses.erase(status)
	battle.hud.card_status_event(hero, _status_event(BattleEvent.Type.STATUS_EXPIRED, hero, status))
	assert_bool(battle.hud.ult_ready(hero)).is_true()


func _status_event(type: BattleEvent.Type, hero: Combatant, status: ActiveStatus) -> BattleEvent:
	var ev := BattleEvent.new(type)
	ev.target = hero
	ev.status = status
	return ev
