extends GdUnitTestSuite
## The repeat speed of a hero's ultimate, and the clock rate it sets.


func test_short_rate() -> void:
	assert_float(UltimatePace.short_rate(4.3, 2.0)).is_equal_approx(2.15, 0.001)
	assert_float(UltimatePace.short_rate(1.5, 2.0)).is_equal(1.0)
	assert_float(UltimatePace.short_rate(4.0, 0.0)).is_equal(1.0)


func test_cinematic_rate_speeds_the_game_not_the_sound() -> void:
	var clock: BattleClock = auto_free(BattleClock.new())
	clock.set_cinematic(3.0)
	assert_float(Engine.time_scale).is_equal_approx(3.0, 0.001)
	assert_float(AudioServer.playback_speed_scale).is_equal_approx(1.0, 0.001)
	clock.reset()
	assert_float(Engine.time_scale).is_equal_approx(1.0, 0.001)


func _event(type: BattleEvent.Type, team: Combatant.Team) -> BattleEvent:
	var ev := BattleEvent.new(type)
	ev.target = Combatant.new()
	ev.target.team = team
	return ev


## A blow that uses up an enemy's shield sends STATUS_EXPIRED mid-hit: it must not end the ultimate early,
## and the shield's break waits until the ultimate is over, like an enemy's new status.
func test_shield_used_up_mid_ultimate_waits_and_does_not_close() -> void:
	var enemy_gone := _event(BattleEvent.Type.STATUS_EXPIRED, Combatant.Team.ENEMY)
	assert_bool(UltimatePace.closes(enemy_gone)).is_false()
	assert_bool(UltimatePace.plays_after(enemy_gone)).is_true()
	var party_gone := _event(BattleEvent.Type.STATUS_EXPIRED, Combatant.Team.PARTY)
	assert_bool(UltimatePace.closes(party_gone)).is_false()
	assert_bool(UltimatePace.plays_after(party_gone)).is_false()
	assert_bool(UltimatePace.plays_after(_event(BattleEvent.Type.STATUS_APPLIED, Combatant.Team.ENEMY))).is_true()
	assert_bool(UltimatePace.closes(_event(BattleEvent.Type.TURN_STARTED, Combatant.Team.PARTY))).is_true()


## A follow-up attack set off by an ultimate starts after it, and the points it collected show after it too.
func test_a_follow_up_attack_waits_for_the_ultimate() -> void:
	assert_bool(UltimatePace.closes(_event(BattleEvent.Type.FOLLOW_UP_ATTACK, Combatant.Team.ENEMY))).is_true()
	assert_bool(UltimatePace.plays_after(_event(BattleEvent.Type.FOLLOW_UP_POINTS, Combatant.Team.PARTY))).is_true()
	assert_bool(UltimatePace.closes(_event(BattleEvent.Type.FOLLOW_UP_POINTS, Combatant.Team.PARTY))).is_false()
