extends GdUnitTestSuite
## The toughness preview: BattleSim.matchup's "layers" says what really happens when the move hits.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _sim(hero_element: StringName, layers := 5) -> BattleSim:
	var hero := F.hero(&"h", 100000, 100, 0, 100)
	hero.elements.assign([hero_element])
	var foe := F.enemy(&"e", 100000, 100, 0, 50)
	foe.weaknesses.assign([&"fire"])
	foe.shield_layers = layers
	return BattleSim.new([hero], [foe], F.balance(), 1)


## The previewed number against the layers the move then takes; asking must change nothing.
func _check(sim: BattleSim, expected: int) -> void:
	var move: MoveData = sim.party[0].moves[0]
	var foe := sim.enemies[0]
	var before := foe.layers
	var shown: int = sim.matchup(sim.party[0], move, foe)["layers"]
	assert_int(foe.layers).is_equal(before)
	assert_int(shown).is_equal(expected)
	var events := sim.perform(move, foe)
	assert_int(F.events_of(events, BattleEvent.Type.LAYER_LOST).size()).is_equal(expected)


func _three_hits(sim: BattleSim) -> void:
	var damage: DamageEffect = sim.party[0].moves[0].effects[0]
	damage.hits = 3


func test_a_matching_move_takes_one_layer() -> void:
	_check(_sim(&"fire"), 1)


func test_a_move_that_does_not_match_takes_none() -> void:
	_check(_sim(&"water"), 0)


func test_every_hit_takes_a_layer_but_never_more_than_are_left() -> void:
	var sim := _sim(&"fire")
	_three_hits(sim)
	_check(sim, 3)
	sim = _sim(&"fire", 2)
	_three_hits(sim)
	_check(sim, 2)


func test_no_move_and_an_ally_show_nothing() -> void:
	var sim := _sim(&"fire")
	assert_int(sim.matchup(sim.party[0], null, sim.enemies[0])["layers"]).is_equal(0)
	assert_int(sim.matchup(sim.party[0], sim.party[0].moves[0], sim.party[0])["layers"]).is_equal(0)
