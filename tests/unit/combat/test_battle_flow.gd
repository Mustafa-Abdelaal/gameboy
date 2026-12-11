extends GdUnitTestSuite
## Defeat, victory, loss, and determinism.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func test_defeated_unit_leaves_the_turn_order() -> void:
	var hero := F.hero(&"h", 1000, 500, 50, 200)
	var weak := F.enemy(&"weak", 1, 10, 0, 150)
	var strong := F.enemy(&"strong", 100000, 10, 50, 100)
	var sim := BattleSim.new([hero], [weak, strong], F.balance(), 1)
	var target := sim.enemies[0]
	assert_array(sim.preview_turns(6)).contains([target])
	var events := sim.perform(sim.current_actor().skills[0], target)
	var defeated := F.events_of(events, BattleEvent.Type.UNIT_DEFEATED)
	assert_int(defeated.size()).is_equal(1)
	assert_object(defeated[0].target).is_same(target)
	assert_bool(target.is_alive()).is_false()
	assert_array(sim.preview_turns(10)).not_contains([target])
	assert_array(sim.valid_targets(sim.current_actor().skills[0])).not_contains([target])
	for i in 10:
		assert_object(sim.current_actor()).is_not_same(target)
		F.play_turn(sim)


func test_victory_ends_the_battle() -> void:
	var hero := F.hero(&"h", 1000, 500, 50, 200)
	var foe := F.enemy(&"e", 1, 10, 0, 100)
	var sim := BattleSim.new([hero], [foe], F.balance(), 1)
	var basic := sim.current_actor().skills[0]
	var events := sim.perform(basic, sim.enemies[0])
	var last: BattleEvent = events[-1]
	assert_int(last.type).is_equal(BattleEvent.Type.BATTLE_ENDED)
	assert_int(last.outcome).is_equal(BattleSim.Outcome.VICTORY)
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.VICTORY)
	assert_bool(sim.is_over()).is_true()
	assert_object(sim.current_actor()).is_null()
	assert_array(sim.perform(basic, sim.enemies[0])).is_empty()
	assert_array(sim.preview_turns(3)).is_empty()


func test_defeat_ends_the_battle() -> void:
	var hero := F.hero(&"h", 1, 10, 0, 50)
	var foe := F.enemy(&"e", 1000, 500, 50, 200)
	var sim := BattleSim.new([hero], [foe], F.balance(), 1)
	var events := sim.run_enemy_turn()
	var last: BattleEvent = events[-1]
	assert_int(last.type).is_equal(BattleEvent.Type.BATTLE_ENDED)
	assert_int(last.outcome).is_equal(BattleSim.Outcome.DEFEAT)
	assert_bool(sim.is_player_turn()).is_false()


func test_enemy_turn_does_nothing_on_a_player_turn() -> void:
	var sim := BattleSim.new([F.hero(&"h", 1000, 10, 50, 200)], [F.enemy(&"e")], F.balance(), 1)
	assert_array(sim.run_enemy_turn()).is_empty()


func test_same_seed_gives_the_same_battle() -> void:
	var b := F.balance()
	b.base_crit_chance = 0.3
	var party := [F.hero(&"a", 2000, 150, 50, 110), F.support(&"b", 2000, 100, 50, 95)]
	var foes := [F.enemy(&"x", 1500, 120, 40, 100), F.enemy(&"y", 1500, 120, 40, 90)]
	var first := F.auto_play(BattleSim.new(party, foes, b, 7))
	var second := F.auto_play(BattleSim.new(party, foes, b, 7))
	var other := F.auto_play(BattleSim.new(party, foes, b, 8))
	assert_int(first.size()).is_greater(10)
	assert_array(Array(second)).is_equal(Array(first))
	assert_array(Array(other)).is_not_equal(Array(first))


func test_all_enemies_skill_killing_the_last_enemies_wins() -> void:
	var hero := F.hero(&"h", 1000, 500, 50, 200)
	var a := F.enemy(&"a", 1, 10, 0, 100)
	var b := F.enemy(&"b", 1, 10, 0, 100)
	var sim := BattleSim.new([hero], [a, b], F.balance(), 1)
	var skill := sim.current_actor().skill_of_kind(SkillData.Kind.SKILL)
	assert_bool(skill.targets_opponents() and not skill.needs_target_choice()).is_true()
	var events := sim.perform(skill)
	assert_int(F.events_of(events, BattleEvent.Type.UNIT_DEFEATED).size()).is_equal(2)
	var last: BattleEvent = events[-1]
	assert_int(last.type).is_equal(BattleEvent.Type.BATTLE_ENDED)
	assert_int(last.outcome).is_equal(BattleSim.Outcome.VICTORY)
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.VICTORY)


## A hero whose every action costs skill points it doesn't have (bad data the
## validator would flag) loses its turn instead of freezing the battle.
func test_hero_with_no_usable_action_skips_the_turn() -> void:
	var b := F.balance()
	b.skill_point_start = 0
	var hero := F.hero(&"h", 1000, 10, 50, 100)  # same speed: hero first, then the enemy
	hero.basic.skill_point_change = -1
	var foe := F.enemy(&"e", 100000, 10, 50, 100)
	var sim := BattleSim.new([hero], [foe], b, 1)
	assert_bool(sim.is_player_turn()).is_true()
	assert_array(sim.usable_actions()).is_empty()
	var events := sim.skip_turn()
	assert_int(events[0].type).is_equal(BattleEvent.Type.TURN_SKIPPED)
	assert_object(events[0].source).is_same(sim.party[0])
	assert_int(events[-1].type).is_equal(BattleEvent.Type.TURN_STARTED)
	assert_object(sim.current_actor()).is_same(sim.enemies[0])
	assert_int(sim.turn_number).is_equal(2)
	# The battle keeps going: play a few rounds with the skipping hero.
	var lines := F.auto_play(sim, 10)
	assert_bool(" ".join(lines).contains("TURN_SKIPPED src=" + sim.party[0].key)).is_true()


func test_skip_turn_is_refused_when_an_action_is_usable() -> void:
	var sim := BattleSim.new([F.hero(&"h", 1000, 10, 50, 200)], [F.enemy(&"e")], F.balance(), 1)
	assert_array(sim.skip_turn()).is_empty()
	assert_int(sim.turn_number).is_equal(1)
