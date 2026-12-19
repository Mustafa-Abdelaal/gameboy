extends Node
## Records the Master bus while the real AudioHub plays the music, then each hit sound alone, then a
## pile-up of the loudest moments, and watches the music dip. tools/measure_mix.sh runs it and reads the WAVs.
##   tools/godot.sh headless res://tools/measure_mix.tscn -- --out=<folder>

const HITS: Array[StringName] = [&"hit_light", &"welt_basic_hit", &"hit_heavy", &"welt_skill_hit", &"hit_crit", &"enemy_defeat", &"ultimate_blast", &"welt_ult_hit", &"boss_break",
		&"layers_break", &"archer_light_hit", &"mydei_light_hit", &"saber_light_hit"]
const MUSIC_SECONDS := 15.0  # tune-ok
const SOUND_SECONDS := 0.7  # tune-ok

var _out := ""
var _rec := AudioEffectRecord.new()
var _hub: AudioHub


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_hub = AudioHub.get_hub(get_tree())
	await get_tree().process_frame
	await get_tree().process_frame
	_hub.music_volume = 1.0
	_hub.sfx_volume = 1.0
	_hub.master_volume = 1.0
	_hub.apply_volumes()
	AudioServer.add_bus_effect(0, _rec)  # after the limiter: this is what reaches the speakers

	_hub.play_music(&"battle_loop")
	await _wait(_hub.map.music_fade_time + 0.2)
	await _record("music", MUSIC_SECONDS)

	# Each file of each hit, alone, at full level (no random quieter or pitch).
	# The music of the golden battle's boss wave, for the same comparison.
	_hub.play_music(&"boss_loop")
	await _wait(_hub.map.music_fade_time + 0.2)
	await _record("music_boss", MUSIC_SECONDS)

	var originals := {}
	for e in _hub.map.sounds:
		originals[e.key] = [e.path, e.variants]
		e.volume_random_db = 0.0
		e.pitch_random = 0.0
		e.cooldown = 0.0
	var music_bus := AudioServer.get_bus_index(AudioHub.MUSIC_BUS)
	AudioServer.set_bus_mute(music_bus, true)
	for key in HITS:
		var entry := _hub.map.entry(key)
		var paths: Array[String] = [entry.path]
		paths.append_array(entry.variants)
		for i in paths.size():
			entry.path = paths[i]
			entry.variants = [] as Array[String]
			_rec.set_recording_active(true)
			_hub.play_sfx(key)
			await _wait(SOUND_SECONDS)
			_save("%s.%d" % [key, i])
			_silence()
			await _wait(0.1)
		entry.path = originals[key][0]
		entry.variants = originals[key][1]
	AudioServer.set_bus_mute(music_bus, false)

	# Everything big at once, over the music at its normal level.
	_hub._duck_until = 0
	_hub.apply_volumes()
	_rec.set_recording_active(true)
	for key in HITS:
		_hub.play_sfx(key)
	await _wait(2.0)
	_save("pileup")
	_silence()

	# The dip: time down and time back, in real milliseconds.
	_hub._duck_until = 0
	_hub.apply_volumes()
	var base := AudioServer.get_bus_volume_db(music_bus)
	var start := Time.get_ticks_msec()
	var low := base
	var down := 0
	var back := 0
	_hub.play_sfx(&"ultimate_blast")
	var hold: float = _hub.map.entry(&"ultimate_blast").duck_seconds
	while Time.get_ticks_msec() - start < int((hold + 2.0) * 1000.0):  # tune-ok
		await get_tree().process_frame
		var now := AudioServer.get_bus_volume_db(music_bus)
		var t := Time.get_ticks_msec() - start
		if now < low - 0.01:  # tune-ok
			low = now
			down = t
		if back == 0 and t > int(hold * 1000.0) and now >= base - 0.01:  # tune-ok
			back = t - int(hold * 1000.0)  # tune-ok
	print("duck: %.1f dB, down in %d ms, back %d ms after the hold" % [low - base, down, back])
	get_tree().quit()


func _record(file: String, seconds: float) -> void:
	_rec.set_recording_active(true)
	await _wait(seconds)
	_save(file)


func _save(file: String) -> void:
	_rec.set_recording_active(false)
	_rec.get_recording().save_to_wav(_out.path_join(file + ".wav"))


func _silence() -> void:
	for p in _hub._pool:
		p.stop()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
