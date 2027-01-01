extends GdUnitTestSuite
## Who a cue is aimed at (CuePlayer._aimed_at), and where a companion stands when a hero aims at himself.


func _event(source: Combatant, targets: Array[Combatant], target: Combatant = null) -> BattleEvent:
	var ev := BattleEvent.new(BattleEvent.Type.ACTION_USED)
	ev.source = source
	ev.targets = targets
	ev.target = target
	return ev


func test_a_move_only_on_the_caster_is_aimed_at_the_caster() -> void:
	var hero := Combatant.new()
	assert_object(CuePlayer._aimed_at(_event(hero, [hero]))).is_same(hero)


func test_other_moves_are_aimed_as_before() -> void:
	var hero := Combatant.new()
	var ally := Combatant.new()
	var foe := Combatant.new()
	assert_object(CuePlayer._aimed_at(_event(hero, [ally]))).is_same(ally)
	assert_object(CuePlayer._aimed_at(_event(hero, [hero, ally]))).is_same(ally)
	assert_object(CuePlayer._aimed_at(_event(hero, [hero, ally], foe))).is_same(foe)  # a blow's own target
	assert_object(CuePlayer._aimed_at(_event(hero, []))).is_null()


func test_a_companion_stands_before_a_hero_who_aims_at_himself() -> void:
	var home := Vector3(1.0, 0.0, 2.0)
	var forward := Vector3(0.0, 0.0, -1.0)
	var ahead := CompanionView.ahead_of(home, home, forward, true, &"front_of_target")
	assert_vector(home - ahead).is_equal(home + forward)  # "front of the target" is before him
	assert_vector(CompanionView.ahead_of(home, home, forward, true, &"beside_hero")).is_equal(forward)


func test_a_companion_still_goes_toward_somebody_else() -> void:
	var ahead := CompanionView.ahead_of(Vector3.ZERO, Vector3(3.0, 1.0, 0.0), Vector3.FORWARD, false, &"front_of_target")
	assert_vector(ahead).is_equal(Vector3.RIGHT)
