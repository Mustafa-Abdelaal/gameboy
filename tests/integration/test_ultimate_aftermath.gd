extends GdUnitTestSuite
## Everything a hero's ultimate causes (deaths, breaks, a status, the boss's phase change) plays
## only once the ultimate is over: takeover gone, HUD back, the attacker's clip finished.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const HEROES: Array[StringName] = [&"alice", &"archer", &"welt", &"madara"]
const SPEED := 4.0  # tune-ok
const TIMEOUT_MS := 60000  # tune-ok
const FAR_FROM_DEAD := 100000  # tune-ok


func after_test() -> void:
	Engine.time_scale = 1.0
	RunSetup.fixed_encounter = &""
	RunSetup.golden_flag_used = false


func test_full_ultimate_kill_and_break_play_after_it(timeout := 960000) -> void:  # tune-ok
	for hero in HEROES:
		await _kill_and_break(hero, &"full")


func test_short_ultimate_kill_and_break_play_after_it(timeout := 960000) -> void:  # tune-ok
	for hero in HEROES:
		await _kill_and_break(hero, &"short")


func test_skipped_ultimate_kill_and_break_play_after_it(timeout := 960000) -> void:  # tune-ok
	for hero in HEROES:
		await _kill_and_break(hero, &"skip")


## The owner's report: Welt's ultimate breaks the boss and pushes him into his second phase.
func test_boss_break_and_phase_play_after_the_ultimate(timeout := 960000) -> void:  # tune-ok
	var battle := await _golden()
	for enemy: Combatant in battle.sim.enemies:
		enemy.hp = 1
	await _ultimate(battle, &"welt", &"full", {})
	var ok: bool = await _wait_until(func() -> bool: return battle._choosing and battle.sim.enemies[0].data.get("id") == &"flame_reaver")
	if not ok:
		print("choosing=", battle._choosing, " wave=", battle.run.wave, " enemies=", battle.sim.enemies.map(func(u: Combatant) -> String: return "%s %d" % [u.data.get("id"), u.hp]), " ult=", battle._ult, " player=", battle.sim.is_player_turn(), " over=", battle.sim.is_over(), " holding=", battle._director.is_holding(), " moving=", battle._director.is_moving(), " blending=", battle._director.is_blending())
	assert_bool(ok).override_failure_message("the boss wave never started").is_true()

	var boss: Combatant = battle.sim.enemies[0]
	boss.hp = int(boss.max_hp * (boss.data as EnemyData).phases[0].hp_threshold / 100.0) + 1  # tune-ok
	boss.layers = 1
	var view: CombatantView = battle.views[boss.key]
	var label: Label = battle._boss_hud._name_label
	var title := label.text
	var seen := await _ultimate(battle, &"welt", &"full", {
		"broken": func() -> bool: return battle.statuses[boss.key]._layers_label.visible,
		"phase clip": func() -> bool: return view.clip_position(view.moment_clip(&"phase_change")) != INF,
		"phase bar": func() -> bool: return label.text != title,
	})
	_assert_after(seen, ["broken", "phase clip", "phase bar"], "welt on the boss")


## One wave-1 enemy dies and the other breaks, both on the ultimate's first hit.
func _kill_and_break(hero: StringName, mode: StringName) -> void:
	var battle := await _golden()
	var dies: Combatant = battle.sim.enemies[0]
	var breaks: Combatant = battle.sim.enemies[1]
	dies.hp = 1
	breaks.max_hp = FAR_FROM_DEAD
	breaks.hp = FAR_FROM_DEAD
	breaks.layers = 1
	var caster: Combatant = battle.sim.party.filter(func(u: Combatant) -> bool: return u.data.get("id") == hero)[0]
	breaks.weaknesses = EffectContext.elements_of(caster, battle.sim.ultimate_of(caster)).duplicate()  # only a weakness takes a layer
	var probes := {
		"dies hit": _hp_changed(battle, dies.key),
		"breaks hit": _hp_changed(battle, breaks.key),
		"death": func() -> bool: return battle.views[dies.key]._defeated,
		"broken": func() -> bool: return battle.statuses[breaks.key]._layers_label.visible,
	}
	var reactions := ["death", "broken"]
	if hero == &"welt":  # his ultimate also slows
		var chips: StatusChips = battle.statuses[breaks.key].chips
		var before := chips.chip_count()
		probes["status"] = func() -> bool: return chips.chip_count() > before
		reactions.append("status")
	var seen := await _ultimate(battle, hero, mode, probes)
	var case := "%s %s" % [hero, mode]
	assert_bool(dies.is_alive()).override_failure_message(case + ": nothing died").is_false()
	_assert_after(seen, reactions, case)
	await _wait_until(func() -> bool: return battle._choosing)  # the reactions are still playing
	# The death no longer holds back the hit on the next enemy.
	assert_bool(seen.has("dies hit") and seen.has("breaks hit")).override_failure_message(case + ": a hit is missing").is_true()
	if seen.has("dies hit") and seen.has("breaks hit"):
		assert_int(absi(seen["breaks hit"].frame - seen["dies hit"].frame)).override_failure_message(case + ": the two hits landed apart").is_less_equal(1)
	battle.free()


func _golden() -> Node3D:
	RunSetup.fixed_encounter = &"golden"
	RunSetup.golden_flag_used = false
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	var ok: bool = await _wait_until(func() -> bool: return battle._choosing)
	assert_bool(ok).override_failure_message("the player never got a turn").is_true()
	return battle


func _hp_changed(battle: Node3D, key: String) -> Callable:
	var status: Node = battle.statuses[key]
	var before: int = status._hp
	return func() -> bool: return status._hp != before


## Plays `hero_id`'s ultimate to the next turn. Returns, for each probe that came true, the frame it
## first did and what was still going on then.
func _ultimate(battle: Node3D, hero_id: StringName, mode: StringName, probes: Dictionary) -> Dictionary:
	var hero: Combatant = battle.sim.party.filter(func(u: Combatant) -> bool: return u.data.get("id") == hero_id)[0]
	hero.energy = hero.max_energy
	battle._clock.set_speed(SPEED)
	if mode == &"short":
		battle._pace._seen[hero.key] = true
	assert_bool(battle.sim.queue_ultimate(hero, null)).is_true()
	battle._play(battle.sim.resolve_all())

	var view: CombatantView = battle.views[hero.key]
	var seen := {}
	var lit := false
	var frame := 0
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while seen.size() < probes.size() or battle._ult != null:
		if Time.get_ticks_msec() > deadline:
			break
		await get_tree().process_frame
		frame += 1
		if not is_instance_valid(view):
			break  # the next wave has built its own views
		if battle._takeover.is_on():
			lit = true
			if mode == &"skip":
				battle._pace.skip()
		for probe: String in probes:
			if not seen.has(probe) and probes[probe].call():
				seen[probe] = {
					"frame": frame,
					"takeover": battle._takeover.is_on(),
					"pace": battle._pace.is_on(),
					"open": battle._ult != null,
					"hud hidden": not battle._hud_was_visible.is_empty(),
					"clip running": view.ultimate_clip() != &"" and view.clip_position(view.ultimate_clip()) < view.clip_length(view.ultimate_clip()),
				}
	assert_bool(lit).override_failure_message("%s %s: the ultimate never took over" % [hero_id, mode]).is_true()
	return seen


func _assert_after(seen: Dictionary, reactions: Array, case: String) -> void:
	for reaction: String in reactions:
		assert_bool(seen.has(reaction)).override_failure_message("%s: '%s' never played" % [case, reaction]).is_true()
		if not seen.has(reaction):
			continue
		for state: String in ["takeover", "pace", "open", "hud hidden", "clip running"]:
			assert_bool(seen[reaction][state]).override_failure_message("%s: '%s' played while %s" % [case, reaction, state]).is_false()


## Waits frame by frame until `condition` is true; false on timeout.
func _wait_until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true
