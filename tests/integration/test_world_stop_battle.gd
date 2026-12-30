extends "res://tests/integration/cue_battle_suite.gd"
## Stopped time (the world_stop cue, WorldStop) in the real battle: who stands still, what hangs in the air, when
## the held hits show, and that everything goes on again however the move ends. No look tests: the owner judges those.

const COMPANION_LOOK := "res://game/dev/companions/stand_in_look.tres"
const STOPS_AT := -40
const LATE := 40  # frames after the last blow
const TOUGH := 1000000


func _stop_cues(holds := true) -> Array[TimelineCue]:
	var start := _cue(&"world_stop", STOPS_AT, TimelineCue.Scope.MOVE, TimelineCue.TIME_STOPS)
	start.holds_hits = holds
	return [start, _cue(&"world_stop", LATE, LAST, TimelineCue.TIME_RUNS)]


func _stopped_battle(holds := true) -> Node3D:
	var battle := _battle("ultimate", _stop_cues(holds))
	for enemy: Combatant in battle.sim.enemies:
		enemy.max_hp = TOUGH
		enemy.hp = TOUGH
		battle.statuses[enemy.key].set_hp(TOUGH, TOUGH)
	return battle


func _is_stopped(battle: Node3D) -> bool:
	return await _until(func() -> bool: return battle._cues.world_stop.is_on())


func _runs(battle: Node3D) -> bool:
	return await _until(func() -> bool: return not battle._cues.world_stop.is_on())


## Waits until `count` hits are held back.
func _holds(battle: Node3D, count: int) -> bool:
	return await _until(func() -> bool: return _numbers_held(battle) >= count)


func _numbers_held(battle: Node3D) -> int:
	return battle._cues.world_stop._held.filter(func(h: Dictionary) -> bool: return h["kind"] == &"number").size()


func _blows(battle: Node3D) -> Array[BattleEvent]:
	return battle._cues._expected.filter(func(ev: BattleEvent) -> bool: return ev.type == BattleEvent.Type.DAMAGE_DEALT)


func _hp_shown(battle: Node3D, unit: Combatant) -> int:
	return battle.statuses[unit.key]._hp


func _check_time_runs(battle: Node3D) -> void:
	assert_bool(battle._cues.world_stop.is_on()).is_false()
	assert_array(battle._cues.world_stop._held).is_empty()
	for key: String in battle.views:
		var view: CombatantView = battle.views[key]
		assert_bool(view.is_stopped()).override_failure_message("%s still stands" % key).is_false()
		assert_bool(view.can_process()).override_failure_message("%s is still off" % key).is_true()
		assert_float(view._time_factor).override_failure_message("%s has another pace" % key).is_equal(1.0)
	assert_bool(battle._stage_root.can_process()).is_true()


func test_everyone_but_the_attacker_stands_still_and_goes_on() -> void:
	var battle := _stopped_battle()
	var colour: float = battle.lighting.current().saturation
	var over := _fire(battle, "ultimate")
	assert_bool(await _is_stopped(battle)).is_true()
	assert_bool(await _holds(battle, _blows(battle).size())).is_true()  # the blows' own slow-down changes nothing
	for key: String in battle.views:
		var view: CombatantView = battle.views[key]
		if view != _hero(battle):
			assert_float(view.time_factor()).override_failure_message("%s moves" % key).is_equal(0.0)
			assert_bool(view.can_process()).is_false()
	assert_bool(_hero(battle).is_stopped()).is_false()
	assert_bool(battle._stage_root.can_process()).is_false()
	assert_float(battle._cues.world_stop._grey).is_equal(1.0)
	assert_float(battle.lighting._env.adjustment_saturation).is_less(colour * 0.2)
	assert_bool(await _runs(battle)).is_true()
	_check_time_runs(battle)
	assert_bool(await _until(func() -> bool: return battle._cues.world_stop._grey == 0.0)).is_true()
	assert_float(battle.lighting._grey).is_equal(0.0)
	assert_bool(await _is_over(over)).is_true()
	_check_settled(battle)


func test_effects_hang_and_run_on() -> void:
	var battle := _stopped_battle()
	battle.fx._ring(Vector3.ZERO, Color.WHITE, 1.0, 5.0)
	var before: Node3D = battle.fx.get_child(-1)
	var over := _fire(battle, "ultimate")
	assert_bool(await _is_stopped(battle)).is_true()
	assert_bool(before.can_process()).is_false()
	battle.fx._ring(Vector3.ZERO, Color.WHITE, 1.0, 0.2)
	var during: Node3D = battle.fx.get_child(-1)
	var player: FxSchedulePlayer = auto_free(FxSchedulePlayer.new())
	battle.add_child(player)
	player.world_stop = battle._cues.world_stop
	player.play(_schedule(), _hero(battle), _foe(battle), [_foe(battle)] as Array[Node3D], battle._camera, [] as Array[Node], 0.0)
	assert_bool(await _until(func() -> bool: return not is_instance_valid(during) or not during.can_process())).is_true()
	var size := during.scale.x
	assert_float(size).is_greater(0.2)  # it opened before it hung
	assert_bool(await _holds(battle, _blows(battle).size())).is_true()
	assert_float(during.scale.x).is_equal(size)
	assert_int(player._live.size()).is_equal(1)  # the attacker's own effect is over, the one at the enemy hangs
	assert_bool(battle._cues.world_stop.is_on()).is_true()
	assert_bool(await _runs(battle)).is_true()
	assert_bool(is_instance_valid(during) and during.can_process()).is_true()
	assert_bool(await _until(func() -> bool: return not is_instance_valid(during) and not player.is_playing())).is_true()
	assert_bool(await _is_over(over)).is_true()


## With `hits_in_rounds` the battle goes on while a cue after the last blow still waits for its frame.
func test_blows_in_rounds_keep_time_stopped_until_the_end_cue() -> void:
	var battle := _stopped_battle()
	var timeline: MoveTimeline = _skin.timelines.values()[0]
	timeline.hits_in_turn = true
	timeline.hits_in_rounds = true
	var over := _fire(battle, "ultimate")
	assert_bool(await _is_stopped(battle)).is_true()
	var blows := _blows(battle).size()
	assert_bool(await _holds(battle, blows)).is_true()
	var landed: float = battle._cues._t
	assert_bool(await _runs(battle)).is_true()
	assert_float(battle._cues._t - landed).is_greater(LATE * 0.9 / timeline.fps)
	_check_time_runs(battle)
	assert_bool(await _is_over(over)).is_true()
	_check_settled(battle)


## One effect at the enemy and one on the attacker, 0.2 seconds each.
func _schedule() -> FxSchedule:
	var packed := PackedScene.new()
	var mesh := MeshInstance3D.new()
	packed.pack(mesh)
	mesh.free()
	var schedule := FxSchedule.new()
	for attach: FxScheduleEntry.Attach in [FxScheduleEntry.Attach.TARGET, FxScheduleEntry.Attach.ACTOR]:
		var entry := FxScheduleEntry.new()
		entry.scene = packed
		entry.attach = attach
		entry.seconds = 0.2
		schedule.entries.append(entry)
	return schedule


func test_numbers_and_bars_wait_and_add_up() -> void:
	var battle := _stopped_battle()
	var over := _fire(battle, "ultimate")
	var blows := _blows(battle)
	assert_int(blows.size()).is_greater(1)
	assert_bool(await _is_stopped(battle)).is_true()
	assert_bool(await _holds(battle, blows.size())).is_true()
	for enemy: Combatant in battle.sim.enemies:
		assert_int(_hp_shown(battle, enemy)).is_equal(TOUGH)
	assert_int(battle._move_total).is_equal(0)
	var numbers: int = battle._number_layer.get_child_count()
	assert_bool(await _runs(battle)).is_true()
	assert_int(battle._number_layer.get_child_count()).is_greater_equal(numbers + blows.size())
	var total := 0
	for ev in blows:
		total += ev.amount
	assert_int(battle._move_total).is_equal(total)
	var lost := 0
	for enemy: Combatant in battle.sim.enemies:
		assert_int(_hp_shown(battle, enemy)).is_equal(enemy.hp)
		lost += TOUGH - _hp_shown(battle, enemy)
	assert_int(lost).is_equal(total)
	assert_bool(await _is_over(over)).is_true()


## Without `holds_hits` numbers show at each blow; what a stopped body does still waits.
func test_numbers_show_at_once_without_the_mark() -> void:
	var battle := _stopped_battle(false)
	var over := _fire(battle, "ultimate")
	assert_bool(await _is_stopped(battle)).is_true()
	assert_bool(await _until(func() -> bool: return battle._move_total > 0)).is_true()
	assert_bool(battle._cues.world_stop.is_on()).is_true()
	assert_bool(await _is_over(over)).is_true()
	_check_time_runs(battle)


func test_a_broken_off_move_lets_time_run_and_shows_the_damage() -> void:
	var battle := _stopped_battle()
	_fire(battle, "ultimate")
	assert_bool(await _is_stopped(battle)).is_true()
	assert_bool(await _holds(battle, 1)).is_true()
	var first := _blows(battle)[0]
	battle._stop_move()
	_check_time_runs(battle)
	assert_int(_hp_shown(battle, first.target)).is_less(TOUGH)
	assert_int(battle._move_total).is_greater(0)
	assert_float(battle.lighting._grey).is_equal(0.0)


func test_a_restart_in_stopped_time_starts_clean() -> void:
	var battle := _stopped_battle()
	_fire(battle, "ultimate")
	assert_bool(await _is_stopped(battle)).is_true()
	assert_bool(await _holds(battle, 1)).is_true()
	battle.restart()
	await get_tree().process_frame
	_check_time_runs(battle)
	assert_float(battle.lighting._grey).is_equal(0.0)


func test_the_skip_button_lets_time_run() -> void:
	var battle := _stopped_battle()
	var over := _fire(battle, "ultimate")
	assert_bool(await _is_stopped(battle)).is_true()
	assert_bool(await _holds(battle, 1)).is_true()
	battle._pace.skip()
	await get_tree().process_frame
	await get_tree().process_frame
	_check_time_runs(battle)
	assert_bool(await _is_over(over)).is_true()
	for enemy: Combatant in battle.sim.enemies:
		assert_int(_hp_shown(battle, enemy)).is_equal(enemy.hp)
	_check_settled(battle)


func test_a_target_that_dies_from_a_held_hit_stands_until_time_runs() -> void:
	var battle := _stopped_battle()
	var victim: Combatant = battle.sim.enemies[0]
	victim.hp = 1
	battle.statuses[victim.key].set_hp(1, TOUGH)
	var over := _fire(battle, "ultimate")
	assert_bool(victim.is_alive()).is_false()
	assert_bool(await _is_stopped(battle)).is_true()
	assert_bool(await _holds(battle, 1)).is_true()
	assert_int(_hp_shown(battle, victim)).is_equal(1)
	assert_bool(battle.views[victim.key].visible).is_true()
	assert_bool(await _runs(battle)).is_true()
	assert_int(_hp_shown(battle, victim)).is_equal(0)
	assert_bool(await _is_over(over)).is_true()
	assert_int(battle._pending_hits).is_equal(0)


## A shield used up, a heal: other bars of a stopped target wait in the order they came.
func test_other_bar_events_wait_with_the_hits() -> void:
	var battle := _stopped_battle()
	var over := _fire(battle, "ultimate")
	assert_bool(await _is_stopped(battle)).is_true()
	assert_bool(await _holds(battle, _blows(battle).size())).is_true()
	var heal := BattleEvent.new(BattleEvent.Type.HEALED)
	heal.source = battle.sim.enemies[0]
	heal.target = battle.sim.enemies[0]
	heal.amount = 7
	heal.value = 777
	battle._present(heal)
	assert_int(_hp_shown(battle, heal.target)).is_equal(TOUGH)
	assert_bool(await _runs(battle)).is_true()
	assert_int(_hp_shown(battle, heal.target)).is_equal(777)  # after the hits, as it came
	assert_bool(await _is_over(over)).is_true()


func test_a_companion_moves_in_stopped_time_and_may_vanish() -> void:
	var skin: SkinData = Content.registry.character(HERO).default_skin
	skin.companion = load(COMPANION_LOOK)
	_undo.append(func() -> void: skin.companion = null)
	var battle := _stopped_battle()
	var over := _fire(battle, "ultimate")
	assert_bool(await _is_stopped(battle)).is_true()
	var companion: CompanionView = _hero(battle).companion()
	assert_bool(companion.can_process()).is_true()
	companion.leave()
	assert_bool(await _until(func() -> bool: return companion.state == CompanionView.State.AWAY)).is_true()
	assert_bool(battle._cues.world_stop.is_on()).is_true()
	assert_bool(await _is_over(over)).is_true()
	_check_time_runs(battle)


## A real fight, at normal cue speed: `hero`'s ultimate gets the cues.
func _fight(heroes: Array[int]) -> Node3D:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = 0
	battle.opening_enabled = false
	add_child(battle)
	auto_free(battle)
	battle._set_fast(true)
	assert_bool(await _until(func() -> bool: return battle._choosing)).is_true()
	battle._set_fast(false)
	Engine.time_scale = SPEED
	for enemy: Combatant in battle.sim.enemies:
		enemy.max_hp = TOUGH
		enemy.hp = TOUGH
		battle.statuses[enemy.key].set_hp(TOUGH, TOUGH)
	for i in heroes:
		var hero: Combatant = battle.sim.party[i]
		var tl: MoveTimeline = (load(ULTIMATE) as MoveTimeline).duplicate(true)
		tl.cues.append_array(_stop_cues())
		var skin := hero.skin
		var kept := skin.timelines
		skin.timelines = {battle.sim.ultimate_of(hero).id: tl}
		_undo.append(func() -> void: skin.timelines = kept)
		hero.energy = hero.max_energy
		battle.hud.set_card_energy(hero, hero.max_energy)
	return battle


func test_an_ultimate_on_an_enemys_turn() -> void:
	var battle: Node3D = await _fight([0])
	var enemy: Combatant = battle.sim.living(battle.sim.enemies)[0]
	battle._choosing = false
	battle.sim._current = enemy
	var turn := BattleEvent.new(BattleEvent.Type.TURN_STARTED)
	turn.source = enemy
	await battle._present(turn)
	battle._on_card_pressed(battle.sim.party[0])
	assert_bool(battle._fire_queued()).is_true()
	battle._confirm_selected()
	assert_bool(await _is_stopped(battle)).is_true()
	assert_float(battle.views[enemy.key].time_factor()).is_equal(0.0)  # also the one whose turn it is
	assert_bool(await _runs(battle)).is_true()
	assert_bool(await _until(func() -> bool: return battle._ult_focus == null)).is_true()
	_check_time_runs(battle)
	assert_object(battle._stage_actor).is_same(enemy)


func test_a_second_waiting_ultimate_stops_time_again() -> void:
	var battle: Node3D = await _fight([0, 1])
	battle._on_card_pressed(battle.sim.party[0])
	battle._on_card_pressed(battle.sim.party[1])
	for i in 2:
		var hero: Combatant = battle.sim.party[i]
		assert_bool(await _until(func() -> bool: return battle._aiming == hero)).is_true()
		_check_time_runs(battle)
		battle._confirm_selected()
		assert_bool(await _is_stopped(battle)).is_true()
		for other: Combatant in battle.sim.party:
			if battle.views.has(other.key):
				assert_bool(battle.views[other.key].is_stopped()).is_equal(other != hero)
		assert_bool(await _runs(battle)).is_true()
		_check_time_runs(battle)
	assert_bool(await _until(func() -> bool: return battle._ult == null)).is_true()
