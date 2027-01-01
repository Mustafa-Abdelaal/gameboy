extends GdUnitTestSuite
## The turn list's numbers agree with the simulation: 0 for the unit acting now, never a smaller number
## further down, and the next one is exactly the wait that passes before that unit acts.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _sim(back: Array = [], back_row_wait := 1.0) -> BattleSim:
	var party: Array = [F.hero(&"fast", 1000000, 10, 50, 160), F.hero(&"plain", 1000000, 10, 50, 100)]
	var balance := F.balance()
	balance.assist_turn_delay_multiplier = back_row_wait
	return BattleSim.new(party, [F.enemy(&"slow", 1000000, 10, 50, 70), F.enemy(&"mid", 1000000, 10, 50, 115)], balance, 1, back)


func test_the_numbers_follow_the_order_the_sim_plays() -> void:
	_check_numbers(_sim())


## The back row waits longer between its turns: the list has to count with the same number as the rules.
func test_the_numbers_agree_when_the_back_row_waits_longer() -> void:
	_check_numbers(_sim([F.hero(&"back", 1000000, 10, 50, 300)], 1.5))


func _check_numbers(sim: BattleSim) -> void:
	for turn in 12:
		var order := sim.preview_turns(8)
		var times := TurnTimes.of(order, sim.balance.action_value_base, sim.balance.assist_turn_delay_multiplier)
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
