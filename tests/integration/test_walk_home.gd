extends GdUnitTestSuite
## After every move (light, heavy, ultimate) each hero walks back to their home spot, also when the
## target dies mid-move and when the battle is restarted mid-move.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const HEROES: Array[StringName] = [&"welt", &"archer", &"mydei", &"saber"]
const MOVES: Array[String] = ["light", "heavy", "ultimate"]
## The moves played again with a target that dies (light is covered by the plain walk-home test).
const KILLING_MOVES: Array[String] = ["heavy", "ultimate"]
const HOME_TOLERANCE := 0.05  # tune-ok
const PLAY_FRAMES := 300  # tune-ok
const SETTLE_FRAMES := 120  # tune-ok
const TEST_TIME_SCALE := 8.0  # tune-ok


func after_test() -> void:
	RunSetup.rehearse_hero = &""
	Engine.time_scale = 1.0


func _battle(hero: StringName) -> Node3D:
	RunSetup.rehearse_hero = hero
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	return battle


func _hero_view(battle: Node3D) -> CombatantView:
	return battle.views[battle.sim.party[0].key]


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Plays `which` and waits PLAY_FRAMES frames (the cue player has no "move over" signal; the longest
## move is a few game seconds, the time scale makes that far fewer frames), then until the hero is home.
func _play(battle: Node3D, which: String) -> void:
	Engine.time_scale = TEST_TIME_SCALE
	battle._rehearsal_run(which)
	await _frames(PLAY_FRAMES)
	await _settle(_hero_view(battle))


## Waits until the hero stands home, at most SETTLE_FRAMES frames (a failing test then reads the spot).
func _settle(view: CombatantView) -> void:
	var frames := 0
	while frames < SETTLE_FRAMES and not _is_home(view):
		await get_tree().process_frame
		frames += 1


func _is_home(view: CombatantView) -> bool:
	return view.position.distance_to(view.home_position) < HOME_TOLERANCE


func _check_home(hero: StringName, which: String, view: CombatantView, note: String) -> void:
	assert_bool(_is_home(view)).override_failure_message(
		"%s after %s%s: %s, home %s" % [hero, which, note, view.position, view.home_position]).is_true()


func _walks_home(hero: StringName) -> void:
	var battle := _battle(hero)
	await get_tree().process_frame
	for which in MOVES:
		await _play(battle, which)
		_check_home(hero, which, _hero_view(battle), "")


func _walks_home_when_target_dies(hero: StringName) -> void:
	for which in KILLING_MOVES:
		var battle := _battle(hero)
		await get_tree().process_frame
		battle.sim.enemies[0].hp = 1  # the first blow kills the target
		await _play(battle, which)
		_check_home(hero, which, _hero_view(battle), " (target dies)")


func _home_after_restart(hero: StringName) -> void:
	var battle := _battle(hero)  # one battle: every restart builds a fresh sim anyway
	await get_tree().process_frame
	for which in MOVES:
		Engine.time_scale = TEST_TIME_SCALE
		battle._rehearsal_run(which)
		var view := _hero_view(battle)
		var frames := 0
		while frames < PLAY_FRAMES and view.position.distance_to(view.home_position) < 0.3:  # tune-ok
			await get_tree().process_frame
			frames += 1
		battle.restart()  # F9 and Restart do the same: a new battle
		await get_tree().process_frame
		await _settle(_hero_view(battle))
		_check_home(hero, which, _hero_view(battle), " (restart mid-move)")


func test_welt_walks_home_after_every_move(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _walks_home(&"welt")


func test_welt_walks_home_when_the_target_dies(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _walks_home_when_target_dies(&"welt")


func test_welt_is_home_after_a_restart_mid_move(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _home_after_restart(&"welt")


func test_archer_walks_home_after_every_move(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _walks_home(&"archer")


func test_archer_walks_home_when_the_target_dies(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _walks_home_when_target_dies(&"archer")


func test_archer_is_home_after_a_restart_mid_move(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _home_after_restart(&"archer")


func test_mydei_walks_home_after_every_move(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _walks_home(&"mydei")


func test_mydei_walks_home_when_the_target_dies(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _walks_home_when_target_dies(&"mydei")


func test_mydei_is_home_after_a_restart_mid_move(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _home_after_restart(&"mydei")


func test_saber_walks_home_after_every_move(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _walks_home(&"saber")


func test_saber_walks_home_when_the_target_dies(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _walks_home_when_target_dies(&"saber")


func test_saber_is_home_after_a_restart_mid_move(timeout := 36000000) -> void:  # tune-ok: Engine.time_scale also shortens the test timeout
	await _home_after_restart(&"saber")

