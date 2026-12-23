extends GdUnitTestSuite
## The path, speed, hide, show, react and finisher cues in the real battle scene. Whatever happens in the middle
## of a move (a skip, a restart, a death, fast autoplay, the next move), every body ends at home, visible and
## on its feet, and the world runs at its own speed again.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const HEAVY := "res://content/presentation/timelines/heavy_melee.tres"
const ULTIMATE := "res://content/presentation/timelines/ultimate_template.tres"
const HERO := &"ashbrand"
const SAVE := "user://test_body_cues.cfg"
const LAST := TimelineCue.Scope.LAST_HIT
const TARGET := TimelineCue.Who.TARGET
const ACTOR := TimelineCue.Who.ACTOR
const FLIGHT: Array[String] = ["8 up 1.2 away 0.4 rise", "20 up 1.2 away 1", "30 away 3 fall", "50 home"]
const HIGH := 1.0  # metres: the body really flew
const HOME := 0.05  # metres
const GIVE_UP := 6000  # frames
const SPEED := 2.0

var _skin: SkinData
var _kept: Dictionary


func before_test() -> void:
	SaveStore.path_override = SAVE
	SaveStore._flashes.clear()
	FlashLimiter.reset_for_test()


func after_test() -> void:
	if _skin != null:
		_skin.timelines = _kept
		_skin = null
	RunSetup.rehearse_hero = &""
	RunSetup.fixed_encounter = &""
	FlashLimiter.reset_for_test()
	Engine.time_scale = 1.0
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	SaveStore._flashes.clear()


func _cue(kind: StringName, frame: int, scope := LAST, cue_name := &"", who := TARGET) -> TimelineCue:
	var cue := TimelineCue.new()
	cue.kind = kind
	cue.frame = frame
	cue.scope = scope
	cue.name = cue_name
	cue.who = who
	return cue


func _path(lines: Array[String], frame := 0, scope := LAST, who := TARGET) -> TimelineCue:
	var cue := _cue(&"path", frame, scope, &"", who)
	cue.path = PackedStringArray(lines)
	return cue


func _slow(amount: float, frames: int) -> TimelineCue:
	var cue := _cue(&"speed", 0)
	cue.amount = amount
	cue.frames = frames
	return cue


## A launch, a fly-back, the way home, and the attacker blinking before the blow.
func _everything() -> Array[TimelineCue]:
	return [_path(FLIGHT), _cue(&"react", 0, LAST, &"launch"), _cue(&"react", 36, LAST, &"get_up"), _slow(0.5, 6),
			_cue(&"hide", 2, LAST, &"", ACTOR), _cue(&"show", 8, LAST, &"", ACTOR)]


## The battle of the practising hero, whose move of that kind plays `base` with `cues` added.
func _battle(which: String, cues: Array[TimelineCue]) -> Node3D:
	RunSetup.rehearse_hero = HERO
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	_use(battle, which, cues)
	Engine.time_scale = SPEED
	return battle


func _use(battle: Node3D, which: String, cues: Array[TimelineCue]) -> void:
	var tl: MoveTimeline = (load(ULTIMATE if which == "ultimate" else HEAVY) as MoveTimeline).duplicate(true)
	tl.cues.append_array(cues)
	assert_array(Array(tl.validate())).is_empty()
	var hero: Combatant = battle.sim.party[0]
	_skin = hero.skin
	_kept = _skin.timelines
	_skin.timelines = {_move(battle, which).id: tl}


func _move(battle: Node3D, which: String) -> MoveData:
	var hero: Combatant = battle.sim.party[0]
	return battle.sim.ultimate_of(hero) if which == "ultimate" else hero.move_of_kind(MoveData.Kind.HEAVY)


## Starts the move; the returned array gets one entry when the battle has played it to its end.
func _fire(battle: Node3D, which := "heavy") -> Array:
	var over := []
	var hero: Combatant = battle.sim.party[0]
	var events: Array[BattleEvent]
	if which == "ultimate":
		hero.energy = hero.max_energy
		assert_bool(battle.sim.queue_ultimate(hero, battle.sim.enemies[0])).is_true()
		events = battle.sim.resolve_all()
	else:
		events = battle.sim.perform(_move(battle, which), battle.sim.enemies[0])
	assert_bool(events.is_empty()).is_false()
	var run := func() -> void:
		await battle._play(events)
		over.append(true)
	run.call()
	return over


func _foe(battle: Node3D, index := 0) -> CombatantView:
	return battle.views[battle.sim.enemies[index].key]


func _hero(battle: Node3D) -> CombatantView:
	return battle.views[battle.sim.party[0].key]


## Waits until `done` says true. False when it never did.
func _until(done: Callable) -> bool:
	for i in GIVE_UP:
		if done.call():
			return true
		await get_tree().process_frame
	return false


func _is_over(over: Array) -> bool:
	return await _until(func() -> bool: return not over.is_empty())


func _in_the_air(view: CombatantView) -> bool:
	return await _until(func() -> bool: return view.path_offset().y > HIGH)


func _check_settled(battle: Node3D) -> void:
	for key: String in battle.views:
		var view: CombatantView = battle.views[key]
		assert_vector(view.path_offset()).override_failure_message("%s is not at home" % key).is_equal(Vector3.ZERO)
		assert_float(view.position.distance_to(view.home_position)).override_failure_message("%s stands elsewhere" % key).is_less(HOME)
		assert_bool(view.is_cue_hidden()).override_failure_message("%s is hidden" % key).is_false()
		assert_bool(view.is_reaction_held()).override_failure_message("%s still lies or hangs" % key).is_false()
	assert_bool(battle._clock.is_punching()).is_false()
	assert_int(battle._pending_hits).is_equal(0)


func test_a_heavy_with_every_cue_plays_and_ends_at_home(timeout := 600000) -> void:
	var battle := _battle("heavy", _everything())
	var foe := _foe(battle)
	var over := _fire(battle)
	var seen := {"high": 0.0, "far": 0.0, "hidden": false, "held": false, "slow": false}
	var full: int = battle.sim.enemies[0].max_hp
	await _until(func() -> bool:
		seen.high = maxf(seen.high, foe.path_offset().y)
		seen.far = maxf(seen.far, Vector2(foe.path_offset().x, foe.path_offset().z).length())
		seen.hidden = seen.hidden or _hero(battle).is_cue_hidden()
		seen.held = seen.held or foe.is_reaction_held()
		seen.slow = seen.slow or battle._clock.is_punching()
		return not over.is_empty())
	assert_bool(over.is_empty()).is_false()
	assert_float(seen.high).is_greater(HIGH)
	assert_float(seen.far).is_greater(2.5)
	assert_bool(seen.hidden).is_true()
	assert_bool(seen.held).is_true()
	assert_bool(seen.slow).is_true()
	assert_int(battle.sim.enemies[0].hp).is_less(full)
	_check_settled(battle)


func test_two_moves_back_to_back_both_start_and_end_at_home(timeout := 600000) -> void:
	var battle := _battle("heavy", _everything())
	for i in 2:
		battle.sim.skill_points = 3
		_check_settled(battle)
		var over := _fire(battle)
		assert_bool(await _in_the_air(_foe(battle))).is_true()
		assert_bool(await _is_over(over)).is_true()
		_check_settled(battle)


## The first blow kills, so a cue on the last hit would never come: FIRST_HIT.
func test_a_target_that_dies_lands_first(timeout := 600000) -> void:
	var first := TimelineCue.Scope.FIRST_HIT
	var battle := _battle("heavy", [_path(FLIGHT, 0, first), _cue(&"react", 0, first, &"launch"), _cue(&"react", 36, first, &"get_up")])
	var foe := _foe(battle)
	battle.sim.enemies[0].hp = 1
	_fire(battle)
	assert_bool(await _in_the_air(foe)).is_true()
	assert_bool(foe._defeated).is_false()
	assert_bool(await _until(func() -> bool: return foe._defeated)).is_true()
	assert_vector(foe.path_offset()).is_equal(Vector3.ZERO)
	assert_bool(foe.is_reaction_held()).is_false()


func test_a_restart_in_the_air_leaves_nothing_behind(timeout := 600000) -> void:
	var battle := _battle("heavy", _everything())
	_fire(battle)
	assert_bool(await _in_the_air(_foe(battle))).is_true()
	battle.restart()
	for i in 5:
		await get_tree().process_frame
	_check_settled(battle)


func test_skipping_an_ultimate_in_the_air_ends_at_home(timeout := 600000) -> void:
	var battle := _battle("ultimate", _everything())
	var over := _fire(battle, "ultimate")
	assert_bool(await _in_the_air(_foe(battle))).is_true()
	battle._pace.skip()
	assert_bool(await _is_over(over)).is_true()
	_check_settled(battle)


func test_an_ultimate_skipped_early_leaves_the_bodies_alone(timeout := 600000) -> void:
	var battle := _battle("ultimate", _everything())
	var over := _fire(battle, "ultimate")
	battle._pace.skip()
	var highest := [0.0]
	await _until(func() -> bool:
		highest[0] = maxf(highest[0], _foe(battle).path_offset().y)
		return not over.is_empty())
	assert_bool(over.is_empty()).is_false()
	assert_float(highest[0]).is_equal(0.0)
	_check_settled(battle)


func test_fast_autoplay_leaves_the_bodies_alone(timeout := 600000) -> void:
	var battle := _battle("heavy", _everything())
	battle.fx.fast = true
	var over := _fire(battle)
	var highest := [0.0]
	await _until(func() -> bool:
		highest[0] = maxf(highest[0], _foe(battle).path_offset().y)
		return not over.is_empty())
	assert_bool(over.is_empty()).is_false()
	assert_float(highest[0]).is_equal(0.0)
	_check_settled(battle)


## An area move: each blow sends its own target; the attacker, the one world and a MOVE cue are not doubled.
func test_several_targets_each_fly_and_the_attacker_only_once(timeout := 600000) -> void:
	RunSetup.fixed_encounter = &"five_enemies"
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	var hero: Combatant = battle.sim.party[0]
	var each := _path(FLIGHT, 0, TimelineCue.Scope.EACH_HIT)
	var own := _path(["10 up 1", "20 home"], 0, TimelineCue.Scope.EACH_HIT, ACTOR)
	_use(battle, "heavy", [each, own])
	var action := BattleEvent.new(BattleEvent.Type.ACTION_USED)
	action.source = hero
	action.move = _move(battle, "heavy")
	action.targets.assign(battle.sim.enemies.slice(0, 3))
	battle._cues.begin(action, _skin.timelines[action.move.id], &"")
	var paths_before: int = _hero(battle)._path_id
	for unit: Combatant in action.targets:
		var ev := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
		ev.source = hero
		ev.target = unit
		ev.move = action.move
		ev.amount = 1
		ev.value = unit.hp
		battle._cues.hit(ev)
	var all_up := func() -> bool: return range(3).all(func(i: int) -> bool: return _foe(battle, i).path_offset().y > HIGH)
	assert_bool(await _until(all_up)).is_true()
	assert_vector(_foe(battle, 3).path_offset()).is_equal(Vector3.ZERO)  # not a target
	assert_int(_hero(battle)._path_id).is_equal(paths_before + 1)
	await battle._drain_hits()
	battle._cues.settle_bodies()
	for i in 5:
		assert_vector(_foe(battle, i).path_offset()).is_equal(Vector3.ZERO)
	assert_vector(_hero(battle).path_offset()).is_equal(Vector3.ZERO)


## The speed cue slows the whole world, so everything stays on its frame, and never changes the sound's pitch.
func test_a_speed_cue_slows_the_world_and_ends_by_itself(timeout := 600000) -> void:
	var battle := _battle("heavy", [_slow(0.2, 6)])
	var over := _fire(battle)
	assert_bool(await _until(func() -> bool: return battle._clock.is_punching())).is_true()
	assert_float(battle._clock._punch).is_equal_approx(0.2, 0.001)
	assert_float(AudioServer.playback_speed_scale).is_equal_approx(1.0, 0.001)
	assert_bool(await _until(func() -> bool: return not battle._clock.is_punching())).is_true()
	assert_bool(await _is_over(over)).is_true()
	assert_float(battle._clock._punch).is_equal_approx(1.0, 0.001)


# --- The white-gold flash -------------------------------------------------------

func _last_blow(battle: Node3D) -> BattleEvent:
	var ev := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
	ev.source = battle.sim.party[0]
	ev.target = battle.sim.enemies[0]
	ev.move = _move(battle, "ultimate")
	ev.amount = 1
	ev.value = 100
	ev.hit_index = ev.move.hit_count() - 1
	return ev


## The battle at the last blow of an ultimate, with this finisher (empty = no such cue).
func _at_the_last_blow(finisher: StringName) -> Node3D:
	var cues: Array[TimelineCue] = []
	if finisher != &"":
		cues.append(_cue(&"finisher", 0, LAST, finisher))
	var battle := _battle("ultimate", cues)
	battle._impact.stop()  # the warm-up
	battle._impact.set_process(false)
	FlashLimiter.reset_for_test()
	FlashLimiter.keep_room(true)
	var action := _last_blow(battle)
	action.targets.assign([battle.sim.enemies[0]])
	battle._cues.begin(action, _skin.timelines[action.move.id], &"")
	return battle


func _is_white(battle: Node3D) -> bool:
	var color: Color = battle.fx._flash_rect.color
	return color.a > 0.5 and color.r > 0.9


func test_the_white_gold_flash_replaces_the_drawing_only_when_chosen() -> void:
	for case: Array in [[&"white_gold", true, false], [&"impact", false, true], [&"", false, true]]:
		var battle := _at_the_last_blow(case[0])
		battle._impact_frame(_last_blow(battle))
		assert_bool(_is_white(battle)).override_failure_message("white, finisher '%s'" % case[0]).is_equal(case[1])
		assert_bool(battle._impact.is_showing()).override_failure_message("drawing, finisher '%s'" % case[0]).is_equal(case[2])
		battle._impact.stop()
		_skin.timelines = _kept
		battle.free()


func test_the_white_gold_flash_asks_the_flash_limiter() -> void:
	var battle := _at_the_last_blow(&"white_gold")
	assert_bool(FlashLimiter.begin(self, 0.0, true)).is_true()  # someone else's flash is on the screen
	battle._impact_frame(_last_blow(battle))
	assert_bool(_is_white(battle)).is_false()
	assert_bool(battle._impact.is_showing()).is_false()


func test_the_player_can_switch_the_white_gold_flash_off() -> void:
	var battle := _at_the_last_blow(&"white_gold")
	SaveStore.save_flashes(false)
	battle._impact_frame(_last_blow(battle))
	assert_bool(_is_white(battle)).is_false()
	SaveStore.save_flashes(true)
