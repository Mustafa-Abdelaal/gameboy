extends GdUnitTestSuite
## Welt's real moves (content/moves/welt_*.tres): the light (bouncing) and the ultimate slow the enemies they hit.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _sim(enemy_count: int) -> BattleSim:
	var foes: Array[EnemyData] = []
	for i in enemy_count:
		foes.append(F.enemy(StringName("e%d" % i), 1000000, 1, 100, 10))
	var sim := BattleSim.new([load("res://content/characters/welt.tres") as CharacterData], foes, F.balance(), 1)
	sim.skill_points = 3
	return sim


func test_light_slows_the_enemy_it_hits() -> void:
	var sim := _sim(2)
	var hero := sim.current_actor()
	assert_object(hero).is_same(sim.party[0])
	var foe := sim.enemies[0]
	var before := foe.effective_speed()
	sim.perform(hero.move_of_kind(MoveData.Kind.LIGHT), foe)
	assert_float(foe.effective_speed()).is_less(before)
	assert_float(sim.enemies[1].effective_speed()).is_equal_approx(before, 0.001)


func test_ultimate_slows_every_enemy() -> void:
	var sim := _sim(3)
	var hero := sim.current_actor()
	hero.energy = hero.max_energy
	var before := sim.enemies[0].effective_speed()
	assert_bool(sim.queue_ultimate(hero)).is_true()
	sim.resolve_all()
	for foe in sim.enemies:
		assert_float(foe.effective_speed()).is_less(before)
