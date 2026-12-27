extends GdUnitTestSuite
## The hero theme layer of AudioHub, with short made-up tones. Fades are stepped by hand.


class FakeBattle:
	extends Node
	signal battle_finished(outcome: int)
	var run := RefCounted.new()


var _hub: AudioHub


func _tone(tone_name: String) -> String:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(8000 * 2 * 3)  # three seconds
	for i in 8000 * 3:
		data.encode_s16(i * 2, int(sin(i * 0.3) * 8000.0))
	wav.data = data
	var path := "user://%s.tres" % tone_name
	ResourceSaver.save(wav, path)
	return path


func before_test() -> void:
	var map := AudioMap.new()
	for key: StringName in [&"battle", &"boss", &"one", &"two", &"gone"]:
		var e := AudioEntry.new()
		e.key = key
		e.path = "user://no_such_file.wav" if key == &"gone" else _tone("tone_" + key)
		e.volume_db = -3.0
		map.sounds.append(e)
	_hub = auto_free(AudioHub.new())
	add_child(_hub)
	_hub.map = map
	_hub.set_process(false)


func after_test() -> void:
	_hub.clear_hero_themes(0.0)


func _base_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioHub.MUSIC_BASE_BUS))


func _player(key: StringName) -> AudioStreamPlayer:
	return _hub._theme(key).player


func _listen(seconds := 0.3) -> void:
	await get_tree().create_timer(seconds).timeout


## The sound runs on its own clock: on a busy computer 0.3 seconds of waiting can be 0.02 seconds of music.
func _until_past(player: AudioStreamPlayer, place: float) -> void:
	for _try in 50:
		await _listen(0.1)
		if player.get_playback_position() > place:
			return


func test_it_covers_the_music_which_carries_on_and_changes_underneath() -> void:
	_hub.play_music(&"battle")
	_hub.start_hero_theme(&"one", 1.0)
	_hub._fade_themes(0.5)
	assert_float(_base_db()).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_float(_player(&"one").volume_db).is_equal_approx(-3.0 + linear_to_db(0.5), 0.01)
	_hub._fade_themes(1.0)
	assert_float(_base_db()).is_less(-60.0)
	_hub.play_music(&"boss")
	assert_str(String(_hub._music_key)).is_equal("boss")
	assert_bool(_hub._music[_hub._active_music].playing).is_true()
	_hub.stop_hero_theme(&"", 0.0)
	assert_float(_base_db()).is_equal_approx(0.0, 0.01)


func test_leaving_the_front_row_keeps_the_place_and_a_second_start_does_nothing() -> void:
	_hub.start_hero_theme(&"one", 0.0)
	var player := _player(&"one")
	await _until_past(player, 0.1)
	_hub.set_hero_theme_audible(false, &"", 0.0)
	var at := player.get_playback_position()
	assert_float(at).is_greater(0.1)
	assert_bool(player.stream_paused).is_true()
	assert_float(_base_db()).is_equal_approx(0.0, 0.01)
	_hub.start_hero_theme(&"one", 0.0)
	assert_bool(player.stream_paused).is_true()
	await _listen()
	_hub.set_hero_theme_audible(true, &"", 0.0)
	await _listen(0.1)
	assert_object(_player(&"one")).is_same(player)
	assert_float(player.get_playback_position()).is_between(at, at + 0.25)


func test_an_ultimate_is_above_it_and_it_resumes_where_it_was() -> void:
	_hub.start_hero_theme(&"one", 0.0)
	await _listen()
	_hub.silence_music(0.0)
	_hub._fade_themes(0.0)
	var at := _player(&"one").get_playback_position()
	await _listen()
	assert_bool(_player(&"one").stream_paused).is_true()
	_hub.return_music(0.0)
	_hub._fade_themes(0.0)
	await _listen(0.1)
	assert_bool(_player(&"one").stream_paused).is_false()
	assert_float(_player(&"one").get_playback_position()).is_between(at, at + 0.25)


func test_the_latest_of_two_wins_and_the_earlier_returns() -> void:
	_hub.start_hero_theme(&"one", 0.0)
	await _until_past(_player(&"one"), 0.1)
	_hub.start_hero_theme(&"two", 0.0)
	var first := _player(&"one")
	var at := first.get_playback_position()
	assert_bool(first.stream_paused).is_true()
	assert_bool(_player(&"two").stream_paused).is_false()
	_hub.start_hero_theme(&"one", 0.0)  # already there: it does not jump the queue
	assert_bool(first.stream_paused).is_true()
	_hub.stop_hero_theme(&"", 0.0)
	assert_bool(first.stream_paused).is_false()
	assert_float(first.get_playback_position()).is_greater_equal(at)
	assert_float(at).is_greater(0.1)


func test_a_missing_track_changes_nothing() -> void:
	_hub.start_hero_theme(&"gone", 0.0)
	_hub.start_hero_theme(&"not_in_the_map", 0.0)
	_hub.set_hero_theme_audible(false)
	_hub.stop_hero_theme()
	assert_array(_hub._themes).is_empty()
	assert_float(_base_db()).is_equal_approx(0.0, 0.01)


func test_victory_ends_it_without_uncovering_the_music() -> void:
	_hub.play_music(&"battle")
	_hub.start_hero_theme(&"one", 0.0)
	_hub.stop_music()
	assert_array(_hub._themes).is_empty()
	assert_bool(_hub._music[_hub._active_music].playing).is_false()


func test_the_battle_end_a_restart_and_a_new_scene_clear_it() -> void:
	var before := get_tree().current_scene
	var battle := FakeBattle.new()
	get_tree().root.add_child(battle)
	get_tree().current_scene = battle
	_hub.start_hero_theme(&"one", 0.0)
	_hub._check_battle()
	assert_int(_hub._themes.size()).is_equal(1)
	battle.battle_finished.emit(0)
	assert_array(_hub._themes).is_empty()
	_hub.start_hero_theme(&"one", 0.0)
	battle.run = RefCounted.new()
	_hub._check_battle()
	assert_array(_hub._themes).is_empty()
	_hub.start_hero_theme(&"one", 0.0)
	get_tree().current_scene = before
	_hub._check_battle()
	assert_array(_hub._themes).is_empty()
	battle.free()
