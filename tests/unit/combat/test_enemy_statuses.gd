extends GdUnitTestSuite
## Enemies leave their status effects on heroes (queue row E4): the shipped enemy and move files, run in BattleSim.

const F := preload("res://tests/helpers/combat_fixtures.gd")


## The shipped enemy, made to use only `move_id`, takes the first turn against one slow hero.
## Returns the ids of the statuses that hero then has.
func _statuses_after(enemy_id: String, move_id: StringName) -> Array[StringName]:
	var foe: EnemyData = load("res://content/enemies/%s.tres" % enemy_id).duplicate()
	foe.moves = foe.moves.filter(func(entry: EnemyMoveEntry) -> bool: return entry.move.id == move_id)
	assert_int(foe.moves.size()).is_equal(1)
	var sim := BattleSim.new([F.hero(&"h", 100000, 200, 50, 1)], [foe], F.balance(), 1)
	sim.start()
	sim.run_enemy_turn()
	var ids: Array[StringName] = []
	for status in sim.party[0].statuses:
		ids.append((status.effect as StatusEffect).id)
	return ids


func test_cocolia_frost_judgement_slows() -> void:
	assert_array(_statuses_after("cocolia", &"cocolia_heavy")).contains_exactly([&"placeholder_speed_down"])


func test_silvermane_soldier_guard_breaker_lowers_defense() -> void:
	assert_array(_statuses_after("silvermane_soldier", &"silvermane_soldier_heavy")).contains_exactly([&"enemy_defense_down"])


func test_silvermane_gunner_heavy_shell_lowers_defense() -> void:
	assert_array(_statuses_after("silvermane_gunner", &"silvermane_gunner_heavy")).contains_exactly([&"enemy_defense_down"])


func test_lycan_king_rending_leap_bleeds() -> void:
	assert_array(_statuses_after("lycan_king", &"lycan_king_heavy")).contains_exactly([&"enemy_bleed"])


func test_automaton_grizzly_missile_burst_burns() -> void:
	assert_array(_statuses_after("automaton_grizzly", &"automaton_grizzly_special")).contains_exactly([&"himeko_burn"])


func test_distorter_shattering_blow_slows() -> void:
	assert_array(_statuses_after("aml_minion03", &"aml_minion03_heavy")).contains_exactly([&"placeholder_speed_down"])
