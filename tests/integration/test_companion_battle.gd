extends "res://tests/integration/cue_battle_suite.gd"
## Heroes who fight through a second model, in the real battle scene: a creature that comes for one move, and
## a companion that stays at the hero's side (SkinData.companion) and does the hitting in a move (the companion cue).
## The models are stand-ins from game/dev.

const PROPS := "res://game/dev/props"
const LOOK := "res://game/dev/companions/stand_in_look.tres"
const STRIKES: Array[String] = ["-24 rush front_of_target 1.0 clip Ani_Skill01 hit 32", "0 stay front_of_target 1.0", "14>30 go home"]
const CREATURE := &"stand_in_creature"
const COMES: Array[String] = ["-20 appear beside_hero 1 clip Ani_Skill02_Ready", "-8 hover front_of_target 1 clip Ani_Skill02 hit 40",
		"16>26 fade front_of_target 1"]


func _lines(kind: StringName, lines: Array[String], cue_name := &"") -> TimelineCue:
	var cue := _cue(kind, int(float(lines[0].get_slice(" ", 0))), TimelineCue.Scope.MOVE, cue_name)
	cue.path = PackedStringArray(lines)
	return cue


func test_a_creature_comes_plays_its_clips_and_is_gone_after_the_move(timeout := 600000) -> void:
	var battle := _battle("heavy", [_lines(&"prop", COMES, CREATURE)])
	battle._cues.prop_dir = PROPS
	var clips := {}
	var over := _fire(battle)
	var seen := {"solid": false, "floor": 0.0}
	await _until(func() -> bool:
		for p: PropPlayer.Prop in battle._cues.prop_player._live:
			var body := (p.own as CreatureProp).body
			if p.line >= 0 and body != null:
				clips[body.anim.current_animation.get_slice("/", 1)] = true
				seen.solid = seen.solid or body.gone <= 0.0
				seen.floor = maxf(seen.floor, absf(p.node.global_position.y - _hero(battle).home_position.y))
		return not over.is_empty())
	assert_array(clips.keys()).contains(["Ani_Skill02_Ready", "Ani_Skill02"])
	assert_bool(seen.solid).is_true()
	assert_float(seen.floor).is_less(HOME)
	assert_array(battle._cues.prop_player._live).is_empty()
	_check_settled(battle)


## A battle whose practising hero wears the stand-in companion, from the skin file on as a player's hero would.
func _with_companion(cues: Array[TimelineCue] = []) -> Node3D:
	var skin: SkinData = Content.registry.character(HERO).default_skin
	skin.companion = load(LOOK)
	_undo.append(func() -> void: skin.companion = null)
	return _battle("heavy", cues)


func _is(companion: CompanionView, state: CompanionView.State) -> bool:
	return await _until(func() -> bool: return companion.state == state)


func test_the_companion_stays_through_moves_and_goes_with_its_hero(timeout := 600000) -> void:
	var battle := _with_companion()
	var companion := _hero(battle).companion()
	assert_object(companion).is_not_null()
	assert_bool(await _is(companion, CompanionView.State.HERE)).is_true()
	for i in 1 + 1:
		assert_bool(await _is_over(_fire(battle))).is_true()
		assert_object(_hero(battle).companion()).is_same(companion)
		assert_int(companion.state).is_equal(CompanionView.State.HERE)
	_check_settled(battle)
	companion.hurt()
	await get_tree().process_frame
	assert_str(companion.body.anim.current_animation).contains(String(companion.look.hurt_clip))
	_hero(battle).play_defeat()
	assert_int(companion.state).is_equal(CompanionView.State.LEAVING)
	assert_bool(await _is(companion, CompanionView.State.AWAY)).is_true()
	assert_bool(companion.body.visible).is_false()
	_hero(battle).restore_body()
	assert_bool(await _is(companion, CompanionView.State.HERE)).is_true()
	assert_bool(companion.body.visible).is_true()


func test_every_slot_each_wave_and_a_restart_have_their_companion(timeout := 600000) -> void:
	for hero: CharacterData in Content.registry.all_of(&"CharacterData"):
		var skin := hero.default_skin
		if skin != null and skin.companion == null:
			skin.companion = load(LOOK)
			_undo.append(func() -> void: skin.companion = null)
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	assert_int(battle.sim.party.size()).is_greater(1)
	for again: Callable in [battle._start_wave, battle.restart]:
		again.call()
		await get_tree().process_frame
		for hero: Combatant in battle.sim.party:
			var companion: CompanionView = battle.views[hero.key].companion()
			assert_object(companion).is_not_null()
			assert_bool(await _until(func() -> bool: return companion.state == CompanionView.State.HERE or not companion.is_visible_in_tree())).is_true()
			assert_vector(companion.position).is_equal_approx(companion.look.place, Vector3.ONE * companion.look.hover_height * 2.0)


func test_it_makes_room_when_it_stands_in_a_cameras_way() -> void:
	var eye := Vector3(0.0, 1.0, 10.0)
	var hero := Vector3(0.0, 1.0, 0.0)
	assert_bool(CompanionView.blocks(eye, hero, Vector3(0.2, 1.0, 3.0), 0.5, 1.0)).is_true()  # before the hero
	assert_bool(CompanionView.blocks(eye, hero, Vector3(0.2, 1.0, -1.0), 0.5, 1.0)).is_false()  # behind
	assert_bool(CompanionView.blocks(eye, hero, Vector3(1.5, 1.0, 3.0), 0.5, 1.0)).is_false()  # beside
	assert_bool(CompanionView.blocks(eye, hero, Vector3(0.6, 1.0, 10.2), 0.5, 1.0)).is_true()  # right at the camera


func test_a_skin_takes_over_the_companion_of_its_base() -> void:
	var base := SkinData.new()
	base.id = &"base"
	base.companion = load(LOOK)
	var skin := SkinData.new()
	skin.id = &"look"
	skin.base = base
	assert_object(skin.worn().companion).is_same(base.companion)
	skin.keep_own = [&"companion"] as Array[StringName]
	assert_object(skin.worn().companion).is_null()


func test_the_companion_goes_hits_on_the_blow_and_comes_home_while_the_hero_stands(timeout := 600000) -> void:
	var battle := _with_companion([_lines(&"companion", STRIKES)])
	var tl: MoveTimeline = _skin.timelines[_move(battle, "heavy").id]
	tl.cues.assign(tl.cues.filter(func(c: TimelineCue) -> bool: return not c.kind in [&"travel", &"return"]))
	var companion := _hero(battle).companion()
	assert_bool(await _is(companion, CompanionView.State.HERE)).is_true()
	var home := companion.global_position
	var foe := _foe(battle)
	var seen := {"near": INF, "hero": 0.0, "camera": 0.0, "clips": {}}
	var full: int = battle.sim.enemies[0].max_hp
	var over := _fire(battle)
	await _until(func() -> bool:
		seen.near = minf(seen.near, companion.global_position.distance_to(foe.home_position))
		seen.hero = maxf(seen.hero, _hero(battle).position.distance_to(_hero(battle).home_position))
		seen.clips[companion.body.anim.current_animation.get_slice("/", 1)] = true
		var spot: Variant = battle._cues.thing_spot(&"companion")
		if spot != null:
			seen.camera = maxf(seen.camera, (spot as Vector3).distance_to(home))
		return not over.is_empty())
	assert_float(seen.near).is_equal_approx(1.0 + battle._cues._front_extra(foe), HOME)
	assert_float(seen.hero).is_less(HOME)
	assert_float(seen.camera).is_greater(HIGH)
	assert_array(seen.clips.keys()).contains(["Ani_Skill01"])
	assert_int(battle.sim.enemies[0].hp).is_less(full)
	assert_float(companion.global_position.distance_to(home)).is_less(HOME * 2.0)
	_check_settled(battle)


func test_a_restart_in_the_middle_leaves_nobody_on_the_way(timeout := 600000) -> void:
	var battle := _with_companion([_lines(&"companion", STRIKES)])
	var companion := _hero(battle).companion()
	_fire(battle)
	assert_bool(await _until(func() -> bool: return companion._path != null)).is_true()
	battle.restart()
	await get_tree().process_frame
	assert_object(_hero(battle).companion()._path).is_null()
	assert_int(battle._pending_hits).is_equal(0)


## The stand-in, but only there while a move uses it (CompanionLook.only_in_moves).
func _only_in_moves(cues: Array[TimelineCue] = []) -> Node3D:
	var look: CompanionLook = load(LOOK).duplicate()
	look.only_in_moves = true
	var skin: SkinData = Content.registry.character(HERO).default_skin
	skin.companion = look
	_undo.append(func() -> void: skin.companion = null)
	return _battle("heavy", cues)


func _is_gone(companion: CompanionView) -> bool:
	return await _is(companion, CompanionView.State.AWAY) and not companion.body.visible


## Fires the move and says whether the companion was to be seen in any frame of it.
func _seen_in_move(battle: Node3D) -> bool:
	var companion := _hero(battle).companion()
	var seen := {"body": false}
	var over := _fire(battle)
	await _until(func() -> bool:
		seen.body = seen.body or companion.body.visible
		return not over.is_empty())
	return seen.body


func test_one_that_only_comes_in_moves_is_away_while_waiting_and_in_a_move_without_it(timeout := 600000) -> void:
	var battle := _only_in_moves()
	var companion := _hero(battle).companion()
	for i in 30:
		await get_tree().process_frame
	assert_int(companion.state).is_equal(CompanionView.State.AWAY)
	assert_bool(companion.body.visible).is_false()
	assert_bool(await _seen_in_move(battle)).is_false()
	_hero(battle).play_defeat()
	_hero(battle).restore_body()
	assert_bool(await _is_gone(companion)).is_true()


func test_one_that_only_comes_in_moves_comes_for_the_move_and_leaves_after_it(timeout := 600000) -> void:
	var battle := _only_in_moves([_lines(&"companion", STRIKES)])
	var companion := _hero(battle).companion()
	assert_bool(await _seen_in_move(battle)).is_true()
	assert_bool(await _is_gone(companion)).is_true()
	_check_settled(battle)


func test_one_that_only_comes_in_moves_is_gone_after_a_broken_off_move(timeout := 600000) -> void:
	var battle := _only_in_moves([_lines(&"companion", STRIKES)])
	var companion := _hero(battle).companion()
	_fire(battle)
	assert_bool(await _until(func() -> bool: return companion.body.visible and companion._path != null)).is_true()
	_hero(battle).relocate(_hero(battle).home_position, 1.0, 0.1)  # what a swap does
	assert_object(companion._path).is_null()
	assert_bool(await _is_gone(companion)).is_true()
	battle.restart()
	await get_tree().process_frame
	assert_bool(await _is_gone(_hero(battle).companion())).is_true()


func test_the_stand_comes_in_every_move_of_jotaro() -> void:
	var skin: SkinData = Content.registry.character(&"jotaro").default_skin
	assert_bool(skin.companion.only_in_moves).is_true()
	for move: StringName in [&"jotaro_basic", &"jotaro_light", &"jotaro_heavy", &"jotaro_ultimate"]:
		var cues: Array = skin.timelines[move].cues.filter(func(c: TimelineCue) -> bool: return c.kind == &"companion")
		assert_int(cues.size()).is_equal(1)
		assert_array(CompanionPath.parse(cues[0].path).problems).is_empty()


func test_giornos_stand_comes_when_he_heals_himself(timeout := 600000) -> void:
	RunSetup.rehearse_hero = &"giorno"
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	Engine.time_scale = SPEED
	var hero: Combatant = battle.sim.party[0]
	var view: CombatantView = battle.views[hero.key]
	var events: Array[BattleEvent] = battle.sim.perform(hero.move_of_kind(MoveData.Kind.HEAVY), hero)
	assert_bool(events.is_empty()).is_false()
	battle._play(events)  # not awaited: the companion is watched while the move plays
	assert_bool(await _until(func() -> bool:
		return view.companion()._path != null and view.companion()._target == view)).is_true()
	assert_bool(await _is_gone(view.companion())).is_true()

