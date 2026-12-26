extends GdUnitTestSuite
## Rehearsal mode: one hero alone against the training dummy, the same start every time.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const HERO := &"welt"


func after_test() -> void:
	RunSetup.rehearse_hero = &""
	RunSetup.rehearse_flag_used = false
	Engine.time_scale = 1.0


func _battle() -> Node3D:
	RunSetup.rehearse_hero = HERO
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	return battle


## The menu with its scene changes recorded instead of carried out.
func _menu(opened: Array) -> Control:
	var menu: Control = load("res://game/main/main_menu.tscn").instantiate()
	menu._change_scene = func(path: String) -> void: opened.append(path)
	add_child(menu)
	auto_free(menu)
	return menu


func test_the_rehearse_flag_goes_straight_into_the_battle_once() -> void:
	var opened: Array = []
	var menu := _menu(opened)
	assert_bool(menu._open_rehearsal(PackedStringArray(["--rehearse=welt"]))).is_true()
	assert_array(opened).contains_exactly([BATTLE_SCENE])
	assert_str(String(RunSetup.rehearse_hero)).is_equal("welt")
	assert_bool(menu._open_rehearsal(PackedStringArray(["--rehearse=welt"]))).is_false()  # back on the menu


func test_an_unknown_hero_stays_on_the_menu_and_names_the_valid_ones() -> void:
	var opened: Array = []
	var menu := _menu(opened)
	assert_bool(menu._open_rehearsal(PackedStringArray(["--rehearse=nobody"]))).is_false()
	assert_array(opened).is_empty()
	var message := RunSetup.unknown_hero_message(&"nobody", Content.registry)
	assert_str(message).contains("'nobody'").contains("welt").contains("mash")


func test_rehearsal_battle_has_one_hero_and_one_training_dummy() -> void:
	var battle := _battle()
	assert_int(battle.sim.party.size()).is_equal(1)
	assert_int(battle.sim.back_row.size()).is_equal(0)
	assert_int(battle.sim.support.size()).is_equal(0)
	assert_int(battle.sim.enemies.size()).is_equal(1)
	assert_str(String(battle.sim.enemies[0].data.id)).is_equal("training_dummy")


func test_the_same_basic_move_from_a_fresh_start_does_the_same_damage() -> void:
	var battle := _battle()
	var damage: Array[int] = []
	for i in 2:
		var sim: BattleSim = battle._rehearsal_sim()
		sim.start()
		var enemy := sim.enemies[0]
		var before := enemy.hp
		var hero := sim.current_actor()
		assert_bool(hero.is_party()).is_true()  # the hero always acts first
		var move := hero.move_of_kind(MoveData.Kind.BASIC)
		sim.perform(move, sim.valid_targets(move)[0])
		damage.append(before - enemy.hp)
	assert_int(damage[0]).is_greater(0)
	assert_int(damage[1]).is_equal(damage[0])


## Plays one rehearsal move and returns what the cue player showed: the timeline id it played
## with, whether the enemy lost HP, and whether the hero ended on its home spot.
func _play_move(battle: Node3D, which: String) -> Dictionary:
	Engine.time_scale = 4.0  # tune-ok
	battle._rehearsal_run(which)
	var seen := &""
	var frames := 0
	while frames < 1200:  # tune-ok
		await get_tree().process_frame
		frames += 1
		if battle._cues.active != null and seen == &"":
			seen = battle._cues.active.id
		if seen != &"" and battle._cues.active == null:
			break
	# Give the walk home a moment, then read where the hero stands.
	for i in 90:  # tune-ok
		await get_tree().process_frame
	var hero: CombatantView = battle.views[battle.sim.party[0].key]
	var enemy = battle.sim.enemies[0]
	return {
		"id": seen,
		"damaged": enemy.hp < enemy.max_hp,
		"home": hero.global_position.distance_to(hero.home_position) < 0.05,  # tune-ok
	}


func test_welt_basic_light_and_heavy_play_their_own_timelines_and_walk_home() -> void:
	var battle := _battle()
	await get_tree().process_frame
	for pair in [["basic", "welt_basic"], ["light", "welt_light"], ["heavy", "welt_heavy"]]:
		var result: Dictionary = await _play_move(battle, pair[0])
		assert_str(String(result["id"])).is_equal(pair[1])
		assert_bool(result["damaged"]).is_true()
		assert_bool(result["home"]).is_true()
