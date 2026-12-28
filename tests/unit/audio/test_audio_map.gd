extends GdUnitTestSuite
## Every sound in content/audio/audio.tres loads as a real, non-empty stream (variants and music too).

var _map: AudioMap = load("res://content/audio/audio.tres")


func _length(stream: AudioStream) -> float:
	return stream.get_length()


func test_every_file_loads_with_length() -> void:
	for e in _map.sounds:
		var paths: Array[String] = [e.path]
		paths.append_array(e.variants)
		for p in paths:
			var stream := load(p) as AudioStream
			assert_object(stream).override_failure_message("%s: %s does not load" % [e.key, p]).is_not_null()
			assert_float(_length(stream)).override_failure_message("%s: %s is empty" % [e.key, p]).is_greater(0.0)


func test_layers_name_real_sounds() -> void:
	for e in _map.sounds:
		for layer in e.layers:
			assert_object(_map.entry(layer)).override_failure_message("%s: layer %s" % [e.key, layer]).is_not_null()


func test_required_events_exist() -> void:
	for key in [&"ui_hover", &"ui_click", &"ui_back", &"ui_confirm", &"turn_start", &"swing", &"swing_heavy", &"hit_light", &"hit_heavy", &"hit_crit", &"ultimate_charge", &"ultimate_blast", &"heal", &"hit_shield", &"status_apply", &"enemy_defeat", &"boss_break", &"victory", &"defeat", &"shop_buy", &"node_select", &"battle_loop", &"menu_loop"]:
		assert_object(_map.entry(key)).override_failure_message("missing %s" % key).is_not_null()


func test_hub_creates_four_buses_and_plays() -> void:
	var hub := AudioHub.new()
	add_child(hub)
	hub.map = _map
	for bus in [&"Music", &"SFX", &"UI"]:
		assert_int(AudioServer.get_bus_index(bus)).is_greater(0)
	var before := AudioHub.play_count
	hub.play_sfx(&"hit_heavy")
	hub.play_sfx(&"ui_click")
	assert_int(AudioHub.play_count).is_equal(before + 2)
	hub.play_sfx(&"boss_break")
	hub.play_sfx(&"boss_break")  # cooldown: the second one is skipped
	assert_int(AudioHub.play_count).is_equal(before + 3)
	hub.queue_free()


func test_warmed_sounds_are_read_before_they_play() -> void:
	var hub := AudioHub.new()
	add_child(hub)
	hub.map = _map
	var paths: Array[String] = [_map.entry(&"ui_click").path]
	paths.append_array(_map.entry(&"ui_click").variants)
	hub.warm([&"ui_click", &""])  # a hero without a battle line gives an empty name
	assert_array(hub._warming).contains(paths)
	assert_object(hub._stream_for_path(paths[0])).is_not_null()  # asked for before the reading is done
	for i in 300:
		if hub._warming.is_empty():
			break
		await get_tree().process_frame
	assert_array(hub._warming).is_empty()
	for path in paths:
		assert_object(hub._streams.get(AudioHub._cache_key(path))).is_not_null()
	hub.queue_free()


func test_master_has_one_limiter() -> void:
	for i in 2:
		var hub := AudioHub.new()
		add_child(hub)
		hub.queue_free()
	var found := 0
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			found += 1
	assert_int(found).is_equal(1)


func test_the_duck_fades_down_and_back() -> void:
	var hub := AudioHub.new()
	add_child(hub)
	hub.map = _map
	hub.set_process(false)
	hub.apply_volumes()
	var bus := AudioServer.get_bus_index(AudioHub.MUSIC_BUS)
	var loud := AudioServer.get_bus_volume_db(bus)
	hub.set_ducked(true)
	hub._fade_duck(_map.duck_attack * 0.5)
	assert_float(AudioServer.get_bus_volume_db(bus)).is_equal_approx(loud + _map.duck_db * 0.5, 0.01)
	hub._fade_duck(_map.duck_attack)
	assert_float(AudioServer.get_bus_volume_db(bus)).is_equal_approx(loud + _map.duck_db, 0.01)
	hub.set_ducked(false)
	hub._fade_duck(_map.duck_release * 0.5)
	assert_float(AudioServer.get_bus_volume_db(bus)).is_equal_approx(loud + _map.duck_db * 0.5, 0.01)
	hub.queue_free()


func test_fading_long_sounds_stops_the_swell_and_leaves_short_ones() -> void:
	var hub := AudioHub.new()
	add_child(hub)
	hub.map = _map
	hub.play_sfx(&"alice_ult_swell")
	hub.play_sfx(&"ui_click")
	var swell := hub._pool[0]
	var click := hub._pool[1]
	hub.fade_out_long(&"ui_click")
	hub.fade_out_long(&"alice_ult_swell")
	assert_bool(hub._fades.has(click)).is_false()
	assert_bool(hub._fades.has(swell)).is_true()
	await get_tree().create_timer(_map.cut_sound_fade + 0.2).timeout
	assert_bool(swell.playing).is_false()
	hub.queue_free()


func test_the_second_boss_track_starts_on_the_beat_and_loops_after_its_lead_in() -> void:
	var hub := AudioHub.new()
	add_child(hub)
	hub.map = _map
	var first := _map.entry(&"boss_loop")
	var second := _map.entry(&"boss_loop_phase2")
	hub.play_music(first.key)
	await get_tree().create_timer(0.2).timeout
	hub.play_music(second.key)
	assert_str(String(hub._music_key)).is_equal(String(first.key))  # waiting for the beat
	var asked := Time.get_ticks_msec()
	while hub._music_key != second.key and Time.get_ticks_msec() - asked < 3000:
		hub.play_music(second.key)  # _process does this every frame
		await get_tree().process_frame
	assert_str(String(hub._music_key)).is_equal(String(second.key))
	var player: AudioStreamPlayer = hub._music[hub._active_music]
	assert_float(player.volume_db).is_equal_approx(second.volume_db, 0.01)  # its lead-in is not faded away
	var wav := player.stream as AudioStreamWAV
	assert_int(wav.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
	assert_int(wav.loop_begin).is_equal(int(second.loop_from_seconds * wav.mix_rate))
	assert_int(wav.loop_end).is_equal(int(wav.get_length() * wav.mix_rate))
	hub.queue_free()

