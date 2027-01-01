extends GdUnitTestSuite
## Support zone: permanent buffs, charging skills, no chains, no turns.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _buff_hero(id: StringName, stat: SupportBuff.Stat, share: float) -> CharacterData:
	var c := F.hero(id)
	var buff := SupportBuff.new()
	buff.stat = stat
	buff.share = share
	var skill := MoveData.new()
	skill.id = StringName(id + "_support")
	skill.kind = MoveData.Kind.SUPPORT
	skill.effects.assign([buff])
	c.support_skill = skill
	return c


## A charging supporter: `per` charge per `source` event, a bar of `needed`, hits one enemy for 0.5x.
func _charger(id: StringName, source: MoveData.ChargeSource, per: int, needed: int) -> CharacterData:
	var c := F.hero(id)
	c.support_skill = F.damage_move(StringName(id + "_support"), MoveData.Kind.SUPPORT, 0, 0, 0, false, 0.5)
	c.support_skill.charge_source = source
	c.support_skill.charge_per_event = per
	c.support_skill.charge_needed = needed
	return c


func _sim(support: Array, enemy_hp := 100000) -> BattleSim:
	var front := F.hero(&"front", 1000, 200, 50, 200)
	return BattleSim.new([front], [F.enemy(&"e", enemy_hp, 100, 100, 50)], F.balance(), 1, [], support)


func test_permanent_buffs_add_up_with_statuses_and_raise_hp() -> void:
	var sim := _sim([_buff_hero(&"s1", SupportBuff.Stat.ATTACK, 0.1), _buff_hero(&"s2", SupportBuff.Stat.MAX_HP, 0.2)])
	var unit := sim.party[0]
	assert_float(unit.effective_attack()).is_equal_approx(220.0, 0.01)
	assert_int(unit.max_hp).is_equal(1200)
	assert_int(unit.hp).is_equal(1200)
	sim.adopt_party(sim.party, sim.back_row, sim.support)
	assert_int(unit.max_hp).is_equal(1200)


func test_supporter_takes_no_turns_and_cannot_be_targeted() -> void:
	var sim := _sim([_charger(&"s", MoveData.ChargeSource.HITS_LANDED, 1, 99)])
	assert_array(sim.all_units()).not_contains([sim.support[0]])
	assert_array(sim.preview_turns(6)).not_contains([sim.support[0]])
	assert_bool(BattleSim.can_be_support(F.hero(&"plain"))).is_false()
	assert_bool(BattleSim.can_be_support(_charger(&"c", MoveData.ChargeSource.HITS_LANDED, 1, 5))).is_true()


func test_charging_fires_after_the_move_and_carries_the_rest() -> void:
	# Light is 1 hit on all enemies; use the heavy-less basic: basic = 1 hit, 1 charge each.
	var sim := _sim([_charger(&"s", MoveData.ChargeSource.BASIC_USED, 7, 5)])
	var supporter := sim.support[0]
	var basic := sim.party[0].move_of_kind(MoveData.Kind.BASIC)
	var events := sim.perform(basic, sim.enemies[0])
	assert_int(F.events_of(events, BattleEvent.Type.SUPPORT_CHARGED).size()).is_equal(1)
	assert_int(F.events_of(events, BattleEvent.Type.SUPPORT_FIRED).size()).is_equal(1)
	assert_int(supporter.charge).is_equal(2)
	# The fire is a normal action by the supporter, and it did not charge anything (no chain).
	var used := F.events_of(events, BattleEvent.Type.ACTION_USED)
	assert_object(used[1].source).is_same(supporter)
	assert_int(F.events_of(events, BattleEvent.Type.SUPPORT_CHARGED).size()).is_equal(1)


func test_several_bars_fire_several_times() -> void:
	var sim := _sim([_charger(&"s", MoveData.ChargeSource.DAMAGE_DEALT, 1, 100)])
	var events := sim.perform(sim.party[0].move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])
	var fires := F.events_of(events, BattleEvent.Type.SUPPORT_FIRED).size()
	assert_int(fires).is_greater_equal(1)
	assert_int(sim.support[0].charge).is_less(100)


func test_a_full_bar_waits_until_there_is_somebody_to_hit() -> void:
	var balance := F.balance()
	balance.enemy_field_size = 1  # the second enemy walks in when the first falls
	var sim := BattleSim.new([F.hero(&"front", 1000, 200, 50, 200)], [F.enemy(&"weak", 1, 100, 100, 50), F.enemy(&"next", 100000, 100, 100, 50)],
			balance, 1, [], [_charger(&"s", MoveData.ChargeSource.BASIC_USED, 5, 5)])
	var supporter := sim.support[0]
	var events := sim.perform(sim.party[0].move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])
	assert_int(F.events_of(events, BattleEvent.Type.SUPPORT_CHARGED).size()).is_equal(1)
	assert_int(F.events_of(events, BattleEvent.Type.SUPPORT_FIRED).size()).is_equal(0)
	assert_int(supporter.charge).is_equal(5)
	while not sim.is_player_turn():
		sim.run_enemy_turn()
	events = sim.perform(sim.party[0].move_of_kind(MoveData.Kind.LIGHT))  # charges nothing, but somebody is there now
	assert_int(F.events_of(events, BattleEvent.Type.SUPPORT_CHARGED).size()).is_equal(0)
	var fired := F.events_of(events, BattleEvent.Type.SUPPORT_FIRED)
	assert_int(fired.size()).is_equal(1)
	assert_int(fired[0].targets.size()).is_equal(1)
	assert_int(supporter.charge).is_equal(0)
