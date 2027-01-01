extends GdUnitTestSuite
## The two rules the hub screens ask instead of working out themselves: when one more copy merges a hero,
## and what a weapon adds.

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	registry = Content.registry
	config = registry.run_config()


func _run() -> RunState:
	return RunState.new(config, registry.balance(), [], [], &"short", 7)


func test_a_hero_can_merge_one_copy_short_and_below_the_highest_rank() -> void:
	var run := _run()
	var hero := run.all_heroes()[0]
	var others: Array[OwnedHero] = []
	for i in config.merge_copies - 2:
		others.append(OwnedHero.make(hero.data))
		run.team.add_to_bench(others[i])
		assert_bool(run.team.can_merge(hero)).is_equal(i == config.merge_copies - 3)
	hero.rank = config.max_rank
	for other in others:
		other.rank = config.max_rank
	assert_bool(run.team.can_merge(hero)).is_false()


func test_the_screen_and_the_fight_get_the_same_weapon_bonus() -> void:
	var run := _run()
	var hero := run.all_heroes()[0]
	var bare := run.make_combatant(hero, 0, Board.Zone.FRONT)
	for weapon: WeaponData in config.weapons:
		for rank in range(1, config.weapon_max_rank + 1):
			hero.weapon = OwnedWeapon.make(weapon, rank)
			var armed := run.make_combatant(hero, 0, Board.Zone.FRONT)
			var bonus := run.weapon_bonus(weapon, rank)
			assert_int(bonus["attack"]).is_equal(roundi(weapon.attack * run.weapon_rank_factor(rank)))
			assert_array([armed.max_hp - bare.max_hp, armed.attack - bare.attack, armed.defense - bare.defense,
					armed.speed - bare.speed]).is_equal([bonus["max_hp"], bonus["attack"], bonus["defense"], bonus["speed"]])
			assert_array(WeaponText.values(weapon, rank, run).values()).is_equal(bonus.values())
	assert_array(run.weapon_bonus(null, 1).values()).is_equal([0, 0, 0, 0])
