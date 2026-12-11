extends GdUnitTestSuite
## Healing effects and ally targeting.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _sim() -> BattleSim:
	var healer := F.support(&"s", 1000, 100, 50, 200)
	var tank := F.hero(&"t", 2000, 100, 50, 50)
	var foe := F.enemy(&"e", 100000, 10, 50, 10)
	return BattleSim.new([healer, tank], [foe], F.balance(), 1)


func test_heal_is_capped_at_max_hp() -> void:
	var sim := _sim()
	var tank := sim.party[1]
	tank.hp = tank.max_hp - 10
	var heal := sim.current_actor().skill_of_kind(SkillData.Kind.SKILL)
	var events := sim.perform(heal, tank)
	assert_int(tank.hp).is_equal(tank.max_hp)
	var healed := F.events_of(events, BattleEvent.Type.HEALED)
	assert_int(healed.size()).is_equal(1)
	assert_int(healed[0].amount).is_equal(10)


func test_heal_by_target_max_hp() -> void:
	var sim := _sim()
	var tank := sim.party[1]
	tank.hp = 100
	sim.perform(sim.current_actor().skill_of_kind(SkillData.Kind.SKILL), tank)
	assert_int(tank.hp).is_equal(100 + roundi(tank.max_hp * 0.25))


func test_heal_by_caster_attack_hits_all_allies() -> void:
	var sim := _sim()
	var healer := sim.current_actor()
	for unit in sim.party:
		unit.hp = 100
	healer.energy = healer.max_energy
	sim.perform(healer.skill_of_kind(SkillData.Kind.ULTIMATE))
	for unit in sim.party:
		assert_int(unit.hp).is_equal(100 + healer.attack * 2)


func test_single_ally_skill_cannot_target_an_enemy() -> void:
	var sim := _sim()
	var heal := sim.current_actor().skill_of_kind(SkillData.Kind.SKILL)
	assert_array(sim.valid_targets(heal)).contains_exactly(sim.party)
	assert_array(sim.perform(heal, sim.enemies[0])).is_empty()
