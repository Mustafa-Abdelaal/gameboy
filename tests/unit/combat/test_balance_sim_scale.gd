extends GdUnitTestSuite
## The balance tester's bot scores a move that grows from health by health, not by attack.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const Tool := preload("res://tools/balance_sim.gd")


## One hero (1000 health, 200 attack) whose basic hits for half of its own max health, against an enemy that
## only that health number can kill and a dangerous one. Neither has defense.
func _sim() -> BattleSim:
	var balance := F.balance()
	Tool._balance = balance
	var hero := F.hero(&"a")
	var hit := hero.basic.effects[0] as DamageEffect
	hit.scale_with = HealEffect.ScaleWith.CASTER_MAX_HP
	hit.multiplier = 0.5
	return BattleSim.new([hero], [F.enemy(&"soft", 300, 50, 0), F.enemy(&"threat", 1000000, 300, 0)], balance, 1)


func test_health_scaled_move_is_scored_and_aimed_by_health() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	var move := hero.move_of_kind(MoveData.Kind.BASIC)
	assert_float(Tool._move_damage(sim, hero, move)).is_equal_approx(0.5 * hero.max_hp, 0.01)
	# 500 kills the 300-health enemy; read as attack (100) it would not, and the bot would aim at the dangerous one.
	assert_object(Tool._pick_target(sim, hero, move)).is_same(sim.enemies[0])
