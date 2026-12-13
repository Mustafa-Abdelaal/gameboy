extends GdUnitTestSuite
## Rehearsal mode: one hero alone against the training dummy, the same start every time.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const HERO := &"welt"


func after_test() -> void:
	RunSetup.rehearse_hero = &""
	Engine.time_scale = 1.0


func _battle() -> Node3D:
	RunSetup.rehearse_hero = HERO
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	return battle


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
