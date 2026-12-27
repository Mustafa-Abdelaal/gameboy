extends GdUnitTestSuite
## How a battle opens and how waves are announced: the words on the banner, the glass web, and above all
## that a skip at any moment leaves the battle exactly where the full sequence would have.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const LOOK := "res://content/presentation/transitions.tres"
const TIMEOUT_MS := 30000

var _look: TransitionsConfig


func before_test() -> void:
	_look = load(LOOK)


func after_test() -> void:
	Engine.time_scale = 1.0
	RunSetup.fixed_encounter = &""


## The golden battle with its staged start on (headless runs switch it off by themselves).
func _battle() -> Node3D:
	RunSetup.fixed_encounter = &"golden"
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.opening_enabled = true
	battle.autoplay_actions = 0
	add_child(battle)
	auto_free(battle)
	return battle


func _wait_until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true


func _assert_screen_is_clear(battle: Node3D) -> void:
	assert_bool(battle._entry.glass.is_up()).is_false()
	assert_bool(battle._entry.banner.visible).is_false()
	assert_bool(battle._entry.warning.visible).is_false()


## What every start ends in: nothing over the arena, the HUD back and at rest, every enemy on stage.
func _assert_ready_to_fight(battle: Node3D) -> void:
	_assert_screen_is_clear(battle)
	assert_bool(battle._opening_on).is_false()
	assert_bool(battle.hud.visible).is_true()
	assert_bool(battle._wave_label.visible).is_true()
	assert_bool(battle._status_layer.visible).is_true()
	assert_bool(battle._hud_was_visible.is_empty()).is_true()
	for unit: Combatant in battle.sim.enemies:
		assert_bool(battle.views[unit.key].visible).is_true()


func _assert_boss_is_in(battle: Node3D) -> void:
	_assert_ready_to_fight(battle)
	assert_bool(battle._boss_hud.visible).is_true()
	assert_float(battle._boss_hud.position.y).is_equal(0.0)
	assert_str(String(battle._hub.music_override())).is_equal(String(battle.config.boss_music_key))


func test_banner_words_for_any_number_of_waves() -> void:
	assert_str(WaveBanner.wave_words(_look, 1, 2)).is_equal("Wave 1 of 2")
	assert_str(WaveBanner.wave_words(_look, 2, 2)).is_equal("Wave 2 of 2")
	assert_str(WaveBanner.wave_words(_look, 3, 5)).is_equal("Wave 3 of 5")
	assert_str(WaveBanner.wave_words(_look, 1, 1)).is_empty()  # one wave: nothing to count
	assert_str(WaveBanner.wave_words(_look, 7, 0)).is_equal("Wave 7")  # endless


func test_the_pieces_cover_the_screen_exactly_once() -> void:
	var area := Vector2(1920, 1080)
	var pieces := GlassShatter.pieces(area, area * _look.glass_impact, _look)
	var covered := 0.0
	for piece in pieces:
		var twice := 0.0
		for i in piece.size():
			twice += piece[i].cross(piece[(i + 1) % piece.size()])
		covered += absf(twice) / 2.0
	assert_float(covered).is_equal_approx(area.x * area.y, area.x)
	assert_int(pieces.size()).is_greater(60)
	assert_array(GlassShatter.pieces(area, area * _look.glass_impact, _look)).is_equal(pieces)  # same web every time


func test_an_empty_screen_is_not_a_picture_to_break() -> void:
	var image := Image.create_empty(64, 36, false, Image.FORMAT_RGB8)
	assert_bool(GlassShatter.is_blank(image)).is_true()
	assert_bool(GlassShatter.is_blank(null)).is_true()
	image.fill_rect(Rect2i(10, 10, 20, 10), Color.WHITE)
	assert_bool(GlassShatter.is_blank(image)).is_false()


func test_the_numbers_are_checked() -> void:
	assert_array(_look.validate()).is_empty()
	var broken := _look.duplicate() as TransitionsConfig
	broken.crack_seconds = 0.0
	broken.wave_of_text = "Wave"
	broken.glass_jitter = 2.0
	assert_int(broken.validate().size()).is_equal(3)


func test_the_first_wave_opens_behind_the_glass_and_a_skip_ends_it() -> void:
	var battle := _battle()
	assert_bool(battle._opening_on).is_true()
	assert_bool(battle._entry.glass.is_up()).is_true()
	assert_bool(battle.hud.visible).is_false()
	battle.skip_opening()
	_assert_ready_to_fight(battle)
	assert_bool(battle._director.is_moving()).is_false()
	assert_str(battle._wave_label.text).is_equal("Wave 1 of 2")
	assert_bool(await _wait_until(func() -> bool: return battle._choosing)).is_true()
	_assert_ready_to_fight(battle)


func test_the_boss_waits_for_the_warning() -> void:
	var battle := _battle()
	battle.skip_opening()
	battle._start_wave()
	assert_int(battle.run.wave).is_equal(2)
	assert_bool(battle._entry.glass.is_up()).is_false()  # the glass is only for the way in
	assert_bool(battle.views[battle._boss.key].visible).is_false()
	assert_str(String(battle._hub.music_override())).is_empty()
	assert_bool(await _wait_until(func() -> bool: return battle._entry.banner.visible)).is_true()
	assert_str(battle._entry.banner._label.text).is_equal("Wave 2 of 2")
	assert_bool(await _wait_until(func() -> bool: return battle._entry.warning.visible)).is_true()
	assert_str(battle._entry.warning._name_label.text).is_equal(battle._boss.display_name)
	assert_bool(battle.views[battle._boss.key].visible).is_false()
	assert_bool(await _wait_until(func() -> bool: return battle._choosing)).is_true()  # nobody skipped
	_assert_boss_is_in(battle)


func test_a_skip_at_any_moment_brings_the_boss_in() -> void:
	var battle := _battle()
	battle.skip_opening()
	var moments: Array[Callable] = [
		func() -> bool: return true,
		func() -> bool: return battle._entry.banner.visible,
		func() -> bool: return battle._entry.warning.visible,
		func() -> bool: return battle.views[battle._boss.key].visible,
	]
	for moment in moments:
		battle.run.wave = 1
		battle._start_wave()
		assert_bool(await _wait_until(moment)).is_true()
		battle.skip_opening()
		_assert_boss_is_in(battle)
		assert_bool(battle._director.is_moving()).is_false()
		assert_bool(await _wait_until(func() -> bool: return battle._choosing)).is_true()
		_assert_boss_is_in(battle)


func test_the_next_phase_changes_the_boss_music() -> void:
	var battle := _battle()
	battle.skip_opening()
	battle._start_wave()
	battle.skip_opening()
	_assert_boss_is_in(battle)
	var started := BattleEvent.new(BattleEvent.Type.BOSS_PHASE_STARTED)
	started.source = battle._boss
	started.phase = (battle._boss.data as EnemyData).phases[0]
	battle._present_phase(started)
	var second: StringName = battle.config.boss_phase_music_key
	assert_str(String(second)).is_not_equal(String(battle.config.boss_music_key))
	assert_bool(await _wait_until(func() -> bool: return battle._hub.music_override() == second)).is_true()
	battle.restart()
	assert_str(String(battle._hub.music_override())).is_empty()


func test_a_battle_broken_off_leaves_nothing_on_the_screen() -> void:
	var battle := _battle()
	battle._stop_move()
	_assert_screen_is_clear(battle)
	assert_bool(battle.hud.visible).is_true()
	battle.run.wave = 1
	battle._start_wave()
	assert_bool(await _wait_until(func() -> bool: return battle._entry.warning.visible)).is_true()
	battle.restart()
	assert_int(battle.run.wave).is_equal(1)
	assert_bool(battle._entry.warning.visible).is_false()
	assert_str(String(battle._hub.music_override())).is_empty()
	battle.skip_opening()
	_assert_ready_to_fight(battle)
