extends GdUnitTestSuite
## Statuses stack without a limit, but a fighter always keeps a small share of its speed and damage (balance.tres).

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _stacked(unit: Combatant, stat: StatChangeEffect.Stat, share: float, stacks: int) -> void:
	var effect := StatChangeEffect.new()
	effect.id = &"stacked"
	effect.stat = stat
	effect.share = share
	effect.good = false
	effect.duration = 99
	effect.max_stacks = 0
	var status := ActiveStatus.new(effect, unit, 0)
	status.stacks = stacks
	unit.statuses.append(status)


func test_a_stacked_slow_still_gets_a_turn() -> void:
	var sim := BattleSim.new([F.hero(&"h", 1000000, 1, 50, 100)], [F.enemy(&"e", 1000000, 1, 100, 100)], F.balance(), 1)
	var foe := sim.enemies[0]
	_stacked(foe, StatChangeEffect.Stat.SPEED, -0.3, 50)
	assert_float(foe.effective_speed()).is_equal_approx(10.0, 0.001)  # a tenth of 100
	assert_int(foe.statuses[0].stacks).is_equal(50)  # no cap on the stacks
	var enemy_turns := 0
	for i in 40:
		if not sim.is_player_turn():
			enemy_turns += 1
		F.play_turn(sim)
	assert_int(enemy_turns).is_greater_equal(3)


func test_a_slow_above_the_floor_is_untouched() -> void:
	var sim := BattleSim.new([F.hero(&"h")], [F.enemy(&"e", 1000, 100, 100, 100)], F.balance(), 1)
	_stacked(sim.enemies[0], StatChangeEffect.Stat.SPEED, -0.3, 2)
	assert_float(sim.enemies[0].effective_speed()).is_equal_approx(40.0, 0.001)


func test_stacked_attack_cuts_still_let_damage_through() -> void:
	var sim := BattleSim.new([F.hero(&"h", 1000, 200, 0, 10)], [F.enemy(&"e", 1000, 500, 100, 200)], F.balance(), 1)
	_stacked(sim.enemies[0], StatChangeEffect.Stat.ATTACK, -0.2, 20)
	assert_int(F.events_of(sim.run_enemy_turn(), BattleEvent.Type.DAMAGE_DEALT)[0].amount).is_equal(50)


func test_a_shield_cut_still_lets_damage_through() -> void:
	var sim := BattleSim.new([F.hero(&"h")], [F.enemy(&"e")], F.balance(), 1)
	var shield := ShieldEffect.new()
	shield.id = &"wall"
	shield.damage_reduction = 0.99
	sim.party[0].statuses.append(ActiveStatus.new(shield, sim.party[0], 0))
	assert_int(sim.party[0].reduced(1000)).is_equal(100)


## However a fighter joins: front row, back row, the enemies' queue, a wave's squad, a boss's summons.
func test_every_fighter_that_joins_has_the_floors() -> void:
	var balance := F.balance()
	balance.enemy_field_size = 2
	var phase := BossPhase.new()
	phase.hp_threshold = 50.0
	phase.summons = [F.enemy(&"called")] as Array[EnemyData]
	phase.summon_count = 1
	var boss := F.enemy(&"boss", 1000)
	boss.phases = [phase] as Array[BossPhase]
	var sim := BattleSim.new([F.hero(&"h", 1000, 200, 50, 200)], [boss], balance, 1, [F.hero(&"b")])
	sim.enemies[0].hp = 501
	sim.perform(sim.party[0].move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])
	assert_int(sim.enemies.size()).is_equal(2)
	var wave := BattleSim.new([], [F.enemy(&"e"), F.enemy(&"f"), F.enemy(&"waiting")], balance, 1)
	wave.adopt_party([Combatant.from_character(F.hero(&"run"), 0)] as Array[Combatant], [Combatant.from_character(F.hero(&"back"), 0, true)] as Array[Combatant])
	assert_int(wave.enemy_queue.size()).is_equal(1)
	for unit: Combatant in sim.all_units() + wave.all_units() + wave.enemy_queue:
		_stacked(unit, StatChangeEffect.Stat.SPEED, -0.5, 9)
		assert_float(unit.effective_speed()).override_failure_message(unit.key).is_equal_approx(unit.speed * 0.1, 0.001)
