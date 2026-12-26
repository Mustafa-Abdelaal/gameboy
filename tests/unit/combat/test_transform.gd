extends GdUnitTestSuite
## A hero who changes for the rest of the battle (CharacterData.changed_*, TransformEffect).

const F := preload("res://tests/helpers/combat_fixtures.gd")


## Basic and a heavy that transforms; light and ultimate locked until then.
func _hero() -> CharacterData:
	var c := F.hero(&"t", 1000, 100, 0, 100)
	c.changed_basic = F.damage_move(&"t_basic_after", MoveData.Kind.BASIC, 1, 20, 0, false, 2.0)
	c.changed_light = c.light
	c.changed_heavy = F.damage_move(&"t_heavy_after", MoveData.Kind.HEAVY, -1, 30, 0, false, 1.0)
	c.changed_ultimate = c.ultimate
	c.light = null
	c.ultimate = null
	c.heavy = F._move(&"t_change", MoveData.Kind.HEAVY, -1, 30, 0, MoveData.Pick.NONE, [TransformEffect.new()])
	return c


func _sim(data: CharacterData = null) -> BattleSim:
	return BattleSim.new([data if data != null else _hero()], [F.enemy(&"e", 100000, 1, 0, 10)], F.balance(), 1)


func _change(sim: BattleSim) -> Array[BattleEvent]:
	return sim.perform(sim.party[0].move_of_kind(MoveData.Kind.HEAVY))


func test_locked_before_open_after() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	assert_bool(hero.transformed).is_false()
	assert_bool(hero.is_locked(MoveData.Kind.LIGHT)).is_true()
	assert_bool(hero.is_locked(MoveData.Kind.ULTIMATE)).is_true()
	assert_bool(hero.is_locked(MoveData.Kind.BASIC)).is_false()
	assert_int(sim.usable_actions().size()).is_equal(2)
	var events := _change(sim)
	assert_int(F.events_of(events, BattleEvent.Type.TRANSFORMED).size()).is_equal(1)
	assert_int(F.events_of(events, BattleEvent.Type.DAMAGE_DEALT).size()).is_equal(0)
	assert_bool(hero.transformed).is_true()
	for kind in [MoveData.Kind.BASIC, MoveData.Kind.LIGHT, MoveData.Kind.HEAVY, MoveData.Kind.ULTIMATE]:
		assert_bool(hero.is_locked(kind)).is_false()
	assert_str(String(hero.move_of_kind(MoveData.Kind.BASIC).id)).is_equal("t_basic_after")
	assert_str(String(hero.move_of_kind(MoveData.Kind.HEAVY).id)).is_equal("t_heavy_after")


func test_energy_fills_while_the_ultimate_is_locked() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	hero.energy = hero.max_energy
	assert_bool(sim.can_ultimate(hero)).is_false()
	assert_bool(sim.queue_ultimate(hero)).is_false()
	hero.energy = 0
	_change(sim)
	assert_int(hero.energy).is_equal(30)
	hero.energy = hero.max_energy
	assert_bool(sim.can_ultimate(hero)).is_true()


func test_it_cannot_happen_twice_and_keeps_extra_moves() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	var signature := F.damage_move(&"sig", MoveData.Kind.SIGNATURE, 0, 0, 0, false, 1.0)
	hero.moves.append(signature)
	assert_bool(hero.transform()).is_true()
	assert_bool(hero.transform()).is_false()
	assert_bool(hero.moves.has(signature)).is_true()
	assert_int(hero.moves.size()).is_equal(5)


func test_kept_through_swap_wave_defeat_and_revive() -> void:
	var sim := BattleSim.new([_hero()], [F.enemy(&"e", 100000, 1, 0, 10)], F.balance(), 1, [F.with_assist(F.hero(&"b"))])
	var hero := sim.party[0]
	_change(sim)
	sim._swap_rows(hero, sim.back_row[0], 0, [] as Array[BattleEvent])
	assert_bool(hero.in_back_row).is_true()
	assert_bool(hero.transformed).is_true()
	hero.hp = 0
	var next := BattleSim.new([], [F.enemy(&"e2")], F.balance(), 2)
	hero.hp = hero.max_hp
	next.adopt_party([hero] as Array[Combatant])
	assert_bool(hero.transformed).is_true()
	assert_bool(hero.is_locked(MoveData.Kind.ULTIMATE)).is_false()


func test_a_new_battle_starts_unchanged() -> void:
	var data := _hero()
	_change(_sim(data))
	assert_bool(_sim(data).party[0].transformed).is_false()


func test_content_check() -> void:
	assert_array(Array(ContentValidator.validate([_hero()]))).is_empty()
	var c := _hero()
	c.changed_ultimate = null
	assert_str(", ".join(ContentValidator.validate([c]))).contains("missing ultimate move")
	c = _hero()
	c.heavy = F.damage_move(&"plain", MoveData.Kind.HEAVY, -1, 30, 0, false, 1.0)
	assert_str(", ".join(ContentValidator.validate([c]))).contains("need each other")
	c = _hero()
	c.basic = null
	assert_str(", ".join(ContentValidator.validate([c]))).contains("spends no skill points")


## The shipped Shirou, played by the simple test policy: the change is made and his ultimate comes after it.
func test_a_bot_can_play_shirou() -> void:
	var sim := BattleSim.new([load("res://content/characters/shirou.tres")], [F.enemy(&"e", 100000, 1, 100, 50)], F.balance(), 1)
	var hero := sim.party[0]
	sim.start()
	assert_str(String(hero.move_of_kind(MoveData.Kind.HEAVY).id)).is_equal("shirou_trace_on")
	sim.perform(hero.move_of_kind(MoveData.Kind.HEAVY))
	assert_bool(hero.transformed).is_true()
	var used := {}
	for i in 30:
		for ev in F.play_turn(sim):
			if ev.type == BattleEvent.Type.ACTION_USED and ev.source == hero:
				used[ev.move.id] = true
	assert_array(used.keys()).contains([&"shirou_light", &"shirou_ultimate"])
