extends GdUnitTestSuite
## The balance tester's bot scores a one-enemy move by the very enemy it then aims the move at.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const Tool := preload("res://tools/balance_sim.gd")


## One hero against a weak enemy that takes double damage and a dangerous one that takes normal damage.
func _sim(soft_hp: int) -> BattleSim:
	var balance := F.balance()
	Tool._balance = balance
	var soft := F.enemy(&"soft", soft_hp, 50, 0)
	var threat := F.enemy(&"threat", 1000000, 300, 0)
	var sim := BattleSim.new([F.hero(&"a")], [soft, threat], balance, 1)
	sim.enemies[0].lowest_damage_share = 2.0  # the floor on "damage taken": this one takes double
	return sim


func test_score_uses_the_aimed_at_enemy_not_the_one_that_takes_most() -> void:
	var sim := _sim(1000000)
	var hero := sim.party[0]
	var move := hero.move_of_kind(MoveData.Kind.BASIC)
	assert_object(Tool._pick_target(sim, hero, move)).is_same(sim.enemies[1])
	assert_float(Tool._move_damage(sim, hero, move)).is_equal_approx(hero.effective_attack(), 0.01)


func test_score_follows_the_aim_onto_a_killable_enemy() -> void:
	var sim := _sim(10)
	var hero := sim.party[0]
	var move := hero.move_of_kind(MoveData.Kind.BASIC)
	assert_object(Tool._pick_target(sim, hero, move)).is_same(sim.enemies[0])
	assert_float(Tool._move_damage(sim, hero, move)).is_equal_approx(2.0 * hero.effective_attack(), 0.01)
