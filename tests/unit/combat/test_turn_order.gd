extends GdUnitTestSuite
## Turn order: action value = action_value_base / speed, lowest acts first.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _sim(hero_speed: int, enemy_speed: int) -> BattleSim:
	# Huge HP so nobody dies while we count turns.
	var hero := F.hero(&"fast", 1000000, 10, 50, hero_speed)
	var foe := F.enemy(&"slow", 1000000, 10, 50, enemy_speed)
	return BattleSim.new([hero], [foe], F.balance(), 1)


func test_faster_unit_acts_first() -> void:
	var sim := _sim(200, 100)
	assert_bool(sim.current_actor().is_party()).is_true()
	assert_bool(sim.is_player_turn()).is_true()
	var slow_sim := _sim(100, 200)
	assert_bool(slow_sim.current_actor().is_party()).is_false()


func test_double_speed_acts_about_twice_as_often() -> void:
	var sim := _sim(200, 100)
	var hero_turns := 0
	var enemy_turns := 0
	for i in 60:
		if sim.is_player_turn():
			hero_turns += 1
		else:
			enemy_turns += 1
		F.play_turn(sim)
	assert_int(hero_turns + enemy_turns).is_equal(60)
	assert_int(hero_turns).is_between(2 * enemy_turns - 2, 2 * enemy_turns + 2)


func test_preview_matches_what_really_happens() -> void:
	var sim := _sim(130, 97)
	var preview := sim.preview_turns(12)
	assert_int(preview.size()).is_equal(12)
	for i in 12:
		assert_object(sim.current_actor()).is_same(preview[i])
		F.play_turn(sim)


func test_turn_started_events_name_the_actor() -> void:
	var sim := _sim(200, 100)
	var first := sim.start()
	assert_int(first.size()).is_equal(1)
	assert_int(first[0].type).is_equal(BattleEvent.Type.TURN_STARTED)
	assert_object(first[0].source).is_same(sim.current_actor())
	var events := F.play_turn(sim)
	var last: BattleEvent = events[-1]
	assert_int(last.type).is_equal(BattleEvent.Type.TURN_STARTED)
	assert_object(last.source).is_same(sim.current_actor())


## Party first, then slot order, whenever action values tie.
func test_equal_speed_party_acts_first_every_time() -> void:
	var sim := _sim(100, 100)
	var actors := PackedStringArray()
	for i in 200:
		actors.append("P" if sim.is_player_turn() else "E")
		F.play_turn(sim)
	for i in actors.size():
		assert_str(actors[i]).override_failure_message("turn %d" % (i + 1)).is_equal("P" if i % 2 == 0 else "E")


## Speeds 100 and 50: every second hero turn ties with the enemy's turn
## (both reach 0 at the same moment), and the hero must win each tie.
func test_ties_from_speed_ratios_go_to_the_party() -> void:
	var sim := _sim(100, 50)
	var actors := PackedStringArray()
	for i in 300:
		actors.append("P" if sim.is_player_turn() else "E")
		F.play_turn(sim)
	# Pattern per 200 time units: hero at 100 (tie with nobody), hero and enemy
	# at 200 (tie: hero first) -> P, P, E repeating.
	for i in actors.size():
		assert_str(actors[i]).override_failure_message("turn %d" % (i + 1)).is_equal("E" if i % 3 == 2 else "P")


## Values that are not whole numbers (10000 / 105 and 10000 / 21) still tie
## exactly every 5 hero turns; float drift must not hand a tie to the enemy.
func test_ties_with_uneven_action_values_go_to_the_party() -> void:
	var sim := _sim(105, 21)
	var actors := PackedStringArray()
	for i in 600:
		actors.append("P" if sim.is_player_turn() else "E")
		F.play_turn(sim)
	for i in actors.size():
		assert_str(actors[i]).override_failure_message("turn %d" % (i + 1)).is_equal("E" if i % 6 == 5 else "P")
