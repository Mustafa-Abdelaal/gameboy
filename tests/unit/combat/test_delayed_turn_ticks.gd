extends GdUnitTestSuite
## An ultimate that breaks an enemy at the start of its turn pushes that turn back. Damage over time still
## ticks once for that turn, and every application still gives as many ticks as it lasts turns.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _shock() -> DamageOverTimeEffect:
	var shock := DamageOverTimeEffect.new()
	shock.id = &"shock"
	shock.multiplier = 0.15
	shock.max_stacks = 1
	shock.duration = 2
	shock.good = false
	shock.target = EffectData.Target.ALL_ENEMIES
	return shock


## The enemy (speed 150, one shield layer) acts between the two heroes. The first hero's ultimate takes the layer.
func _sim(ult_effects: Array) -> BattleSim:
	var first := F.hero(&"first", 100000, 145, 50, 200)
	first.ultimate.elements = [&"fire"] as Array[StringName]
	first.ultimate.effects.append_array(ult_effects)
	var foe := F.enemy(&"e", 1000000, 1, 100, 150)
	foe.shield_layers = 1
	foe.weaknesses = [&"fire"] as Array[StringName]
	return BattleSim.new([first, F.hero(&"second", 100000, 145, 50, 140)], [foe], F.balance(), 1)


func _apply(sim: BattleSim, shock: StatusEffect) -> void:
	var events: Array[BattleEvent] = []
	var move := F._move(&"m", MoveData.Kind.BASIC, 0, 0, 0, MoveData.Pick.NONE, [shock])
	var ctx := EffectContext.new(sim.party[0], move, sim.balance, sim.rng, events, sim.party, sim.enemies, null)
	ctx.turn_number = sim.turn_number
	shock.apply(ctx, 0)


## Plays to the enemy's turn, breaks it there with the ultimate, then plays on. Returns the tick amounts.
func _ticks(sim: BattleSim) -> Array[int]:
	var foe := sim.enemies[0]
	var all := _basic(sim)
	assert_object(sim.current_actor()).is_same(foe)
	sim.party[0].energy = sim.party[0].max_energy
	assert_bool(sim.queue_ultimate(sim.party[0])).is_true()
	all.append_array(sim.resolve_all())
	assert_object(sim.current_actor()).is_same(sim.party[1])  # the turn was pushed back
	for i in 14:
		all.append_array(_basic(sim) if sim.is_player_turn() else sim.run_enemy_turn())
	assert_int(foe.statuses.size()).is_equal(0)
	var amounts: Array[int] = []
	for ev in F.events_of(all, BattleEvent.Type.DOT_TICK):
		amounts.append(ev.amount)
	return amounts


func _basic(sim: BattleSim) -> Array[BattleEvent]:
	return sim.perform(sim.current_actor().move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])


func test_a_delayed_turn_does_not_tick_twice() -> void:
	var sim := _sim([])
	_apply(sim, _shock())
	assert_array(_ticks(sim)).is_equal([22, 22])


func test_a_status_from_the_breaking_ultimate_still_ticks_for_its_whole_time() -> void:
	assert_array(_ticks(_sim([_shock()]))).is_equal([22, 22])


func test_a_status_renewed_by_the_breaking_ultimate_ticks_for_its_new_time() -> void:
	var shock := _shock()
	var sim := _sim([shock])
	_apply(sim, shock)
	assert_array(_ticks(sim)).is_equal([22, 22, 22])  # one before the ultimate, two from the renewed Shock
