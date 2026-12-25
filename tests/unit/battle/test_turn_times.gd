extends GdUnitTestSuite
## The turn list's numbers agree with the simulation: 0 for the unit acting now, never a smaller number
## further down, and the next one is exactly the wait that passes before that unit acts.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _sim() -> BattleSim:
	var party: Array = [F.hero(&"fast", 1000000, 10, 50, 160), F.hero(&"plain", 1000000, 10, 50, 100)]
	return BattleSim.new(party, [F.enemy(&"slow", 1000000, 10, 50, 70), F.enemy(&"mid", 1000000, 10, 50, 115)], F.balance(), 1)


func test_the_numbers_follow_the_order_the_sim_plays() -> void:
	var sim := _sim()
	for turn in 12:
		var order := sim.preview_turns(8)
		var times := TurnTimes.of(order, sim.balance.action_value_base)
		assert_int(times.size()).is_equal(order.size())
		assert_float(times[0]).is_equal(0.0)
		for i in range(1, times.size()):
			assert_float(times[i]).override_failure_message("turn %d, place %d: %s" % [turn, i, times]).is_greater_equal(times[i - 1] - 0.01)
		# Someone who is neither acting now nor next: their wait shrinks by exactly the next unit's number.
		var watched: Combatant = null
		for unit in order:
			if unit != order[0] and unit != order[1]:
				watched = unit
				break
		var before := watched.action_value
		F.play_turn(sim)
		assert_object(sim.current_actor()).is_same(order[1])
		assert_float(before - watched.action_value).is_equal_approx(times[1], 0.01)
