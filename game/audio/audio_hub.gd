class_name AudioHub
extends Node
## Plays every sound and the music. No autoload: the first scene that calls
## AudioHub.get_hub(tree) creates one node under the tree root, which then lives on across scenes.
## Sounds come from content/audio/ (AudioMap: audio.tres plus sounds/<hero>.tres). Missing files or a missing map are skipped quietly.
##
##   AudioHub.play(tree, &"ui_click")
##
## Buses (made in code): Music, SFX, UI and Voice, all sent to Master, and Muffled (a low-pass filter) into SFX. Voice has one player (one line at a
## time, by priority) and turns the music down while a line plays. Volumes are linear 0..1. The sliders set
## Master, Music and SFX; UI and Voice follow SFX. Fixed bus levels, variants, layers, cooldowns and ducking come
## from the map (AudioMap / AudioEntry).

const MUSIC_BUS := &"Music"
const MUSIC_BASE_BUS := &"MusicBase"  # scene and boss music, into Music: a hero theme turns it down
const SFX_BUS := &"SFX"
const UI_BUS := &"UI"
const VOICE_BUS := &"Voice"
const MUFFLED_BUS := &"Muffled"
const OPEN_HZ := 20500.0  # a low-pass this high lets everything through; not a setting

static var _hub: AudioHub
## Counts plays; for debug checks only.
static var play_count := 0
static var log_plays := false

var map: AudioMap
var master_volume := 1.0
var music_volume := 1.0
var sfx_volume := 1.0

var _pool: Array[AudioStreamPlayer] = []
var _voice: AudioStreamPlayer
var _voice_priority := 0
var _voice_key := &""
var _voice_latency := 0.0  # seconds between the mix and the speakers, read when a line starts
var _music: Array[AudioStreamPlayer] = []  # two players for crossfading
var _active_music := 0
var _music_key := &""
var _beat_wait_key := &""  # the track that is waiting for the current one's next beat
var _beat_wait_from := -1  # the beat the current track was in when that change was asked for
var _music_held := false  # stop_music was called: the scene's music stays off until release_music or play_music
var _music_override := &""  # plays instead of the scene's own music (a boss track); empty = none
var _music_tween: Tween
var _streams := {}  # key -> AudioStream
var _warming: Array[String] = []  # files being read in the background (warm)
var _ducked := false
var _paused := false  # the battle's pause menu is open
var _resuming := false  # the music is on its way back from a pause
var _wall := 0.0  # 0 = the music as it is, 1 = as if heard through a wall
var _silence := 0.0  # 0 = the music as it is, 1 = none of it (silence_music)
var _silence_to := 0.0
var _silence_speed := 0.0  # share per second of real time
var _last_hover := 0.0
var _last_played := {}  # key -> msec of the last play (cooldowns)
var _last_variant := {}  # key -> index of the last variant picked
var _duck_until := 0
var _duck_now := 0.0  # dB the music is turned down at this moment (fades toward the target)
var _duck_ticks := 0
var _dipped := false  # a menu screen is changing
var _dip_now := 0.0  # dB the music is down for that
var _fades := {}  # player -> the Tween fading it out
var _themes: Array[HeroTheme] = []  # hero themes, the latest last
var _leaving: Array[HeroTheme] = []  # stopped ones, still fading out
var _theme_scene: Node  # the battle the themes belong to: its scene and its run
var _theme_run: Variant


class HeroTheme:
	var key: StringName
	var player: AudioStreamPlayer
	var volume_db := 0.0
	var wanted := true  # false while the hero is off the front row
	var level := 0.0  # share of full loudness, 0..1
	var speed := 0.0  # share per second of real time


## The hub for this tree, created on first use. Safe to call from any _ready.
static func get_hub(tree: SceneTree) -> AudioHub:
	if is_instance_valid(_hub):
		return _hub
	_hub = AudioHub.new()
	_hub.name = "AudioHub"
	_hub.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_hub)
	return _hub


static func play(tree: SceneTree, key: StringName) -> void:
	get_hub(tree).play_sfx(key)


func _ready() -> void:
	var registry := _registry()
	map = registry.audio() if registry != null else null
	_make_bus(MUSIC_BUS)
	_make_bus(MUSIC_BASE_BUS)
	var base := AudioServer.get_bus_index(MUSIC_BASE_BUS)
	AudioServer.set_bus_send(base, MUSIC_BUS)
	AudioServer.set_bus_volume_db(base, 0.0)
	_make_bus(SFX_BUS)
	_make_bus(UI_BUS)
	_make_bus(VOICE_BUS)
	_make_muffled_bus()
	_make_music_wall()
	_add_limiter()
	var pool_size := map.pool_size if map != null else 8  # tune-ok
	for i in maxi(pool_size, 1):
		var p := AudioStreamPlayer.new()
		p.bus = SFX_BUS
		add_child(p)
		_pool.append(p)
	_voice = AudioStreamPlayer.new()
	_voice.bus = VOICE_BUS
	add_child(_voice)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = MUSIC_BASE_BUS
		m.volume_db = -80.0  # tune-ok
		m.finished.connect(_loop_again.bind(m))
		add_child(m)
		_music.append(m)
	var options := registry.options() if registry != null else null
	var saved := SaveStore.load_audio()
	master_volume = saved.get("master", options.default_master_volume if options != null else 1.0)
	music_volume = saved.get("music", options.default_music_volume if options != null else 1.0)
	sfx_volume = saved.get("sfx", options.default_sfx_volume if options != null else 1.0)
	apply_volumes()
	get_tree().node_added.connect(_on_node_added)
	_wire_tree(get_tree().root)


func _registry() -> ContentRegistry:
	var content := get_tree().root.get_node_or_null("Content")
	return content.registry if content != null else null


static func _make_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, &"Master")


## The bus of muffled sounds: made after SFX and sent into it, so the sound slider works on it too.
func _make_muffled_bus() -> void:
	if map == null:
		return
	_make_bus(MUFFLED_BUS)
	var bus := AudioServer.get_bus_index(MUFFLED_BUS)
	AudioServer.set_bus_send(bus, SFX_BUS)
	if AudioServer.get_bus_effect_count(bus) == 0:
		var filter := AudioEffectLowPassFilter.new()
		filter.db = AudioEffectFilter.FILTER_24DB  # steep: the gentlest slope is barely heard
		AudioServer.add_bus_effect(bus, filter)
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz = map.muffled_cutoff_hz


## A low-pass filter on the music itself, off until the game is paused.
func _make_music_wall() -> void:
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	if map == null or _wall_index(bus) >= 0:
		return
	var filter := AudioEffectLowPassFilter.new()
	filter.cutoff_hz = OPEN_HZ
	AudioServer.add_bus_effect(bus, filter)
	AudioServer.set_bus_effect_enabled(bus, _wall_index(bus), false)


static func _wall_index(bus: int) -> int:
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectLowPassFilter:
			return i
	return -1


## One hard limiter on Master, shared by every hub.
func _add_limiter() -> void:
	if map == null:
		return
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = map.limiter_ceiling_db
	limiter.release = map.limiter_release
	AudioServer.add_bus_effect(0, limiter)


## Sets the three volume levels (linear 0..1) on the buses.
func apply_volumes() -> void:
	if not is_inside_tree():
		return  # _ready applies them
	AudioServer.set_bus_volume_db(0, linear_to_db(master_volume))
	var sfx_db := map.sfx_bus_db if map != null else 0.0
	var ui_db := map.ui_bus_db if map != null else 0.0
	var music_db := map.music_bus_db if map != null else 0.0
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(SFX_BUS), linear_to_db(sfx_volume) + sfx_db)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(UI_BUS), linear_to_db(sfx_volume) + ui_db)
	var voice_db := map.voice_bus_db if map != null else 0.0
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(VOICE_BUS), linear_to_db(sfx_volume) + voice_db)
	_duck_now = _duck_target()  # at once: only the fade in _process is gradual
	_set_music_bus()


func _duck_target() -> float:
	if map == null:
		return 0.0
	var target := map.duck_db if (_paused or _ducked or _duck_until > Time.get_ticks_msec()) else 0.0
	if _voice != null and _voice.playing and _voice_priority >= map.voice_duck_min_priority:
		target = minf(target, map.voice_duck_db)
	return target


## The music steps back while a menu screen changes (`on`), and comes back when the new one is in.
func dip_music(on: bool) -> void:
	_dipped = on


func _fade_dip(seconds: float) -> void:
	var target := map.screen_dip_db if _dipped and map != null else 0.0
	if map == null or is_equal_approx(_dip_now, target):
		return
	var time := map.screen_dip_in if _dipped else map.screen_dip_out
	_dip_now = move_toward(_dip_now, target, absf(map.screen_dip_db) * seconds / maxf(time, 0.001))  # tune-ok
	_set_music_bus()


## Moves the music toward its ducked or normal level over `seconds` of real time (hit-stop and slow motion do not count).
func _fade_duck(seconds: float) -> void:
	var target := _duck_target()
	if map == null or is_equal_approx(_duck_now, target):
		_resuming = false
		return
	var back := map.pause_release if _resuming else map.duck_release
	var time := map.duck_attack if target < _duck_now else back
	_duck_now = move_toward(_duck_now, target, maxf(absf(map.duck_db), absf(map.voice_duck_db)) * seconds / maxf(time, 0.001))  # tune-ok
	_set_music_bus()


## The music bus: the slider, the map's level, the duck and the silence of a move.
func _set_music_bus() -> void:
	var music_db := map.music_bus_db if map != null else 0.0
	var share_db := linear_to_db(maxf(1.0 - _silence, 0.0001))  # tune-ok: -80 dB is silence
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(MUSIC_BUS), linear_to_db(music_volume) + music_db + _duck_now + _dip_now + share_db)


## The music fades to silence over `seconds` of real time (-1 = AudioMap.music_out_fade) and stays away until
## return_music. It goes on playing underneath, so it comes back where the song would be by then.
func silence_music(seconds := -1.0) -> void:
	_aim_silence(1.0, seconds if seconds >= 0.0 else (map.music_out_fade if map != null else 0.0))


## The music comes back over `seconds` (-1 = AudioMap.music_out_back). Does nothing when it was never away.
func return_music(seconds := -1.0) -> void:
	_aim_silence(0.0, seconds if seconds >= 0.0 else (map.music_out_back if map != null else 0.0))


## True from silence_music until return_music.
func is_music_silenced() -> bool:
	return _silence_to > 0.0


func _aim_silence(to: float, seconds: float) -> void:
	_silence_to = to
	_silence_speed = 1.0 / seconds if seconds > 0.0 else INF
	if seconds <= 0.0:
		_fade_silence(0.0)


func _fade_silence(seconds: float) -> void:
	if is_equal_approx(_silence, _silence_to):
		return
	_silence = _silence_to if is_inf(_silence_speed) else move_toward(_silence, _silence_to, _silence_speed * seconds)
	_set_music_bus()


## The pause menu (`on`): the music steps down and sounds as if through a wall, and the battle's sounds and
## voices stop where they are. Menu clicks still play.
func set_paused(on: bool) -> void:
	if on == _paused:
		return
	_paused = on
	_resuming = not on
	var players: Array[AudioStreamPlayer] = _pool.duplicate()
	players.append(_voice)
	for player in players:
		if not on:
			player.stream_paused = false
		elif player.playing and player.bus != UI_BUS:
			player.stream_paused = true


func _fade_wall(seconds: float) -> void:
	var target := 1.0 if _paused else 0.0
	if map == null or _wall == target:  # exact: almost zero would leave the filter on
		return
	var time := map.duck_attack if _paused else map.pause_release
	_wall = move_toward(_wall, target, seconds / maxf(time, 0.001))  # tune-ok
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	var index := _wall_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_effect_enabled(bus, index, _wall > 0.0)
	(AudioServer.get_bus_effect(bus, index) as AudioEffectLowPassFilter).cutoff_hz = \
			OPEN_HZ * pow(map.muffled_cutoff_hz / OPEN_HZ, _wall)  # even steps to the ear


func set_ducked(on: bool) -> void:
	_ducked = on  # _process fades to it


## `muffled`: this one play, layers included, sounds as if heard through a wall. A voice line never is.
func play_sfx(key: StringName, muffled := false) -> void:
	if map == null or not is_inside_tree():
		return
	var entry := map.entry(key)
	if entry == null:
		return
	var now := Time.get_ticks_msec()
	var cooldown := entry.cooldown
	if key == &"ui_hover":
		cooldown = maxf(cooldown, map.hover_cooldown)
	if cooldown > 0.0 and now - int(_last_played.get(key, -1000000)) < int(cooldown * 1000.0):  # tune-ok
		return
	if not _play_entry(entry, true, muffled):
		return
	_last_played[key] = now
	if entry.duck_seconds > 0.0:
		_duck_until = maxi(_duck_until, now + int(entry.duck_seconds * 1000.0))  # tune-ok
	play_count += 1
	if log_plays:
		print("audio: play ", key)


## Plays one entry (and, when `with_layers`, its layers), after its delay. False when nothing will play:
## its chance roll failed, it has no loadable sound, or a more important voice line is speaking.
func _play_entry(entry: AudioEntry, with_layers: bool, muffled := false) -> bool:
	if randf() >= entry.chance:
		return false
	var stream := _pick_stream(entry)
	if stream == null:
		return false
	if entry.delay > 0.0:
		get_tree().create_timer(entry.delay, false).timeout.connect(_start.bind(entry, stream, muffled))
	elif not _start(entry, stream, muffled):
		return false
	if with_layers:
		for layer_key in entry.layers:
			var layer := map.entry(layer_key)
			if layer != null:
				_play_entry(layer, false, muffled)
	return true


func _start(entry: AudioEntry, stream: AudioStream, muffled := false) -> bool:
	var player: AudioStreamPlayer
	if entry.bus == VOICE_BUS:
		if _voice.playing and entry.priority < _voice_priority:
			return false
		_voice_priority = entry.priority
		_voice_key = entry.key
		_voice_latency = AudioServer.get_output_latency()
		player = _voice
	else:
		player = _free_player()
	if _fades.has(player):
		(_fades[player] as Tween).kill()  # the player starts something new at its own level
		_fades.erase(player)
	player.stream = stream
	player.bus = MUFFLED_BUS if muffled and entry.bus != VOICE_BUS else entry.bus
	player.volume_db = entry.volume_db - randf() * entry.volume_random_db
	player.pitch_scale = 1.0 + randf_range(-entry.pitch_random, entry.pitch_random)
	player.stream_paused = false
	player.play()
	return true


## One of the entry's files (path + variants), never the same one twice in a row.
func _pick_stream(entry: AudioEntry) -> AudioStream:
	var paths: Array[String] = [entry.path]
	paths.append_array(entry.variants)
	var index := 0
	if paths.size() > 1:
		index = randi() % paths.size()
		if index == int(_last_variant.get(entry.key, -1)):
			index = (index + 1) % paths.size()
		_last_variant[entry.key] = index
	return _stream_for_path(paths[index])


## The file of the voice line sounding right now, or empty.
func voice_path() -> String:
	if _voice == null or not _voice.playing or _voice.stream == null:
		return ""
	return _voice.stream.resource_path


## How many seconds of that line have been heard. It is the sound's own clock: the line runs on through a
## hit-stop, slow motion and a pause, and so does whatever follows this number (the mouth, FacePlayer).
func voice_seconds() -> float:
	if voice_path().is_empty():
		return 0.0
	# The clamp is for films and captures: they draw a frame far slower than the sound is mixed for it.
	var since_mix := minf(AudioServer.get_time_since_last_mix(), 0.05)  # tune-ok
	return maxf(_voice.get_playback_position() + since_mix - _voice_latency, 0.0)


## The hub if there is one yet; unlike get_hub it makes none.
static func existing() -> AudioHub:
	return _hub if is_instance_valid(_hub) else null


## The sound key of that line.
func voice_key() -> StringName:
	return _voice_key


func _free_player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing and not p.stream_paused:
			return p
	return _pool[0]  # all busy: cut the oldest slot


## Plays `key` as looping music, crossfading from the current track. Same key again does nothing.
func play_music(key: StringName) -> void:
	if map == null or not is_inside_tree():
		return
	_music_held = false
	if key == _music_key:
		_beat_wait_key = &""
		return
	if _waits_for_beat(key):
		return
	_beat_wait_key = &""
	_music_key = key
	if _music_tween != null:
		_music_tween.kill()
	var old := _music[_active_music]
	_active_music = 1 - _active_music
	var next := _music[_active_music]
	var entry := map.entry(key)
	var stream := _stream_for(entry, true)
	var fade := map.music_fade_time
	var tween := create_tween().set_parallel(true)
	_music_tween = tween
	var at_once := entry != null and entry.fade_in_seconds >= 0.0
	var fade_in := entry.fade_in_seconds if at_once else fade
	if stream != null:
		next.stream = stream
		next.volume_db = -80.0 if fade_in > 0.0 else entry.volume_db  # tune-ok
		next.play()
		if at_once:
			tween.tween_property(next, "volume_db", entry.volume_db, fade_in)
	if old.playing:
		tween.tween_property(old, "volume_db", -80.0, fade)  # tune-ok
		tween.chain().tween_callback(old.stop)
	if stream == null:
		_music_key = &""
		return
	if not at_once:
		tween.tween_property(next, "volume_db", entry.volume_db, fade_in)
	if log_plays:
		print("audio: music ", key)


## True while a change to `key` has to wait for the playing track's next beat. `_process` asks again every frame.
func _waits_for_beat(key: StringName) -> bool:
	var entry := map.entry(_music_key)
	var player := _music[_active_music]
	if entry == null or entry.beat_seconds <= 0.0 or not player.playing:
		return false
	var beat := floori(player.get_playback_position() / entry.beat_seconds)
	if key != _beat_wait_key:
		_beat_wait_key = key
		_beat_wait_from = beat
	return beat == _beat_wait_from


## Fades the music out and keeps it off: the scene's own music does not start again until
## release_music (or a play_music call).
func stop_music() -> void:
	_music_key = &""
	_music_held = true
	# A hero theme covering the music must not uncover it on its way out.
	var covered := _themes.any(func(t: HeroTheme) -> bool: return t.level >= 1.0)
	clear_hero_themes(map.music_fade_time if map != null else -1.0)
	if covered:
		for m in _music:
			m.stop()
	if _music_tween != null:
		_music_tween.kill()
	var fade := map.music_fade_time if map != null else 1.0  # tune-ok
	for m in _music:
		if m.playing:
			if _music_tween == null or not _music_tween.is_valid():
				_music_tween = create_tween().set_parallel(true)
			_music_tween.tween_property(m, "volume_db", -80.0, fade)  # tune-ok
			_music_tween.tween_callback(m.stop).set_delay(fade)


func release_music() -> void:
	_music_held = false


## `key` plays instead of the current scene's own music until this is called with an empty name.
## A key the map does not know is ignored.
func set_music_override(key: StringName) -> void:
	_music_override = key if map != null and map.entry(key) != null else &""


func music_override() -> StringName:
	return _music_override


# --- Hero themes ---------------------------------------------------------------
# A track of one hero, over the battle and boss music, which go on unheard underneath on their own bus.
# silence_music (an ultimate) is above it: the theme then waits where it is.

## Starts `key` as a hero's theme, fading in over `fade` seconds (-1 = AudioMap.hero_theme_fade_in). The
## latest theme is the one heard. Does nothing if it is already there, or if the track is missing.
func start_hero_theme(key: StringName, fade := -1.0) -> void:
	if map == null or not is_inside_tree() or _theme(key) != null:
		return
	var entry := map.entry(key)
	var stream := _stream_for(entry, true)
	if stream == null:
		return
	if _themes.is_empty():
		_bind_battle()
	var theme := HeroTheme.new()
	theme.key = key
	theme.volume_db = entry.volume_db
	theme.player = AudioStreamPlayer.new()
	theme.player.bus = MUSIC_BUS
	theme.player.stream = stream
	theme.player.volume_db = -80.0  # tune-ok
	add_child(theme.player)
	theme.player.play()
	_themes.append(theme)
	_aim_themes(fade if fade >= 0.0 else map.hero_theme_fade_in)
	if log_plays:
		print("audio: hero theme ", key)


## The hero left the front row (false) or came back (true): the theme fades and keeps its place. `key`
## empty = the latest theme.
func set_hero_theme_audible(on: bool, key := &"", fade := -1.0) -> void:
	var theme := _theme(key)
	if theme == null or theme.wanted == on:
		return
	theme.wanted = on
	_aim_themes(fade if fade >= 0.0 else (map.hero_theme_fade_in if on else map.hero_theme_fade_out))


## Ends one theme (`key` empty = the latest); the one before it comes back.
func stop_hero_theme(key := &"", fade := -1.0) -> void:
	var theme := _theme(key)
	if theme == null:
		return
	_themes.erase(theme)
	_leaving.append(theme)
	var seconds := fade if fade >= 0.0 else map.hero_theme_fade_out
	theme.speed = 1.0 / seconds if seconds > 0.0 else INF
	_aim_themes(seconds)


## Ends every hero theme. The battle's end, its restart and a scene change call it by themselves.
func clear_hero_themes(fade := -1.0) -> void:
	while not _themes.is_empty():
		stop_hero_theme(&"", fade)


func _theme(key: StringName) -> HeroTheme:
	if key == &"":
		return _themes.back() if not _themes.is_empty() else null
	for t in _themes:
		if t.key == key:
			return t
	return null


## The latest theme whose hero is on the field.
func _heard_theme() -> HeroTheme:
	for i in range(_themes.size() - 1, -1, -1):
		if _themes[i].wanted:
			return _themes[i]
	return null


## Every theme still here moves to its new level over `seconds`.
func _aim_themes(seconds: float) -> void:
	for t in _themes:
		t.speed = 1.0 / seconds if seconds > 0.0 else INF
	_fade_themes(0.0)


func _fade_themes(seconds: float) -> void:
	var heard := _heard_theme()
	var sum := 0.0
	for t: HeroTheme in _themes + _leaving:
		var to := 1.0 if t == heard else 0.0
		t.level = to if is_inf(t.speed) else move_toward(t.level, to, t.speed * seconds)
		sum += t.level
		t.player.volume_db = t.volume_db + linear_to_db(maxf(t.level, 0.0001))  # tune-ok
		t.player.stream_paused = _silence >= 1.0 or (t.level <= 0.0 and to <= 0.0)
		if t.level <= 0.0 and _leaving.has(t):
			_leaving.erase(t)
			t.player.queue_free()
	var base := AudioServer.get_bus_index(MUSIC_BASE_BUS)
	if base >= 0:
		AudioServer.set_bus_volume_db(base, linear_to_db(clampf(1.0 - sum, 0.0001, 1.0)))  # tune-ok


## Remembers which battle the themes are for, so they cannot leak out of it.
func _bind_battle() -> void:
	_theme_scene = get_tree().current_scene
	_theme_run = _theme_scene.get(&"run") if _theme_scene != null else null
	if _theme_scene != null and _theme_scene.has_signal(&"battle_finished") \
			and not _theme_scene.is_connected(&"battle_finished", _on_battle_finished):
		_theme_scene.connect(&"battle_finished", _on_battle_finished)


func _check_battle() -> void:
	if _themes.is_empty():
		return
	var scene := get_tree().current_scene
	if not is_instance_valid(_theme_scene):
		if scene != null:
			clear_hero_themes()
	elif scene != _theme_scene or not is_same(scene.get(&"run"), _theme_run):  # another scene, or a restart
		clear_hero_themes()


func _on_battle_finished(_outcome: int) -> void:
	clear_hero_themes()


## Cuts every player still playing `key` (a jingle, when the battle restarts under it).
func stop_sfx(key: StringName) -> void:
	var stream := _stream_for(map.entry(key)) if map != null else null
	if stream == null:
		return
	for p in _pool:
		if p.stream == stream:
			p.stop()


## Fades out every player still playing `key` or one of its layers, if that sound is a long one
## (AudioMap.cut_sound_seconds). Voice lines are left alone.
func fade_out_long(key: StringName) -> void:
	var entry := map.entry(key) if map != null else null
	if entry == null:
		return
	var keys: Array[StringName] = [key]
	keys.append_array(entry.layers)
	for k in keys:
		var stream := _stream_for(map.entry(k))
		if stream == null or stream.get_length() <= map.cut_sound_seconds:
			continue
		for p in _pool:
			if p.stream == stream and p.playing and not _fades.has(p):
				var tween := create_tween().set_ignore_time_scale(true)
				tween.tween_property(p, "volume_db", -60.0, map.cut_sound_fade)  # tune-ok
				tween.tween_callback(p.stop)
				_fades[p] = tween


func _loop_again(player: AudioStreamPlayer) -> void:
	if player.stream != null and player.stream == _music[_active_music].stream:
		player.play()  # backup in case the stream's own loop flag was lost


## Reads the files of these sounds (their variants and layers too) in the background, so the first play of
## one doesn't stop the picture while the disk is read. A sound that is asked for sooner still plays at once.
func warm(keys: Array[StringName]) -> void:
	for key in keys:
		var entry := map.entry(key) if map != null else null
		if entry == null:
			continue
		var paths: Array[String] = [entry.path]
		paths.append_array(entry.variants)
		for layer_key in entry.layers:
			var layer := map.entry(layer_key)
			if layer != null:
				paths.append(layer.path)
				paths.append_array(layer.variants)
		for path in paths:
			if path.is_empty() or path in _warming or _streams.has(_cache_key(path)) or not ResourceLoader.exists(path):
				continue
			if ResourceLoader.load_threaded_request(path) == OK:
				_warming.append(path)


## Keeps the background files that are ready.
func _collect_warm() -> void:
	for path: String in _warming.duplicate():
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_stream_for_path(path)


static func _cache_key(path: String, loop := false, loop_from := 0.0) -> String:
	return "%s|%s|%s" % [path, loop, loop_from]


func _stream_for(entry: AudioEntry, loop := false) -> AudioStream:
	if entry == null:
		return null
	return _stream_for_path(entry.path, loop, entry.loop_from_seconds)


func _stream_for_path(path: String, loop := false, loop_from := 0.0) -> AudioStream:
	if path.is_empty():
		return null
	var cache_key := _cache_key(path, loop, loop_from)
	if _streams.has(cache_key):
		return _streams[cache_key]
	var stream: AudioStream = null
	if path in _warming:
		_warming.erase(path)
		stream = ResourceLoader.load_threaded_get(path) as AudioStream  # waits if it isn't ready yet
	elif ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream is AudioStreamOggVorbis and loop:
		var ogg := (stream as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		ogg.loop = true
		ogg.loop_offset = loop_from
		stream = ogg
	if stream is AudioStreamWAV and loop:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = int(loop_from * wav.mix_rate)
		wav.loop_end = int(wav.get_length() * wav.mix_rate)  # right for compressed WAVs too
		stream = wav
	_streams[cache_key] = stream
	return stream


# --- Buttons and scene music ---------------------------------------------------

func _process(_delta: float) -> void:
	_collect_warm()
	var ticks := Time.get_ticks_msec()
	_fade_duck((ticks - _duck_ticks) / 1000.0)  # tune-ok
	_fade_wall((ticks - _duck_ticks) / 1000.0)  # tune-ok
	_fade_silence((ticks - _duck_ticks) / 1000.0)  # tune-ok
	_fade_dip((ticks - _duck_ticks) / 1000.0)  # tune-ok
	_check_battle()
	_fade_themes((ticks - _duck_ticks) / 1000.0)  # tune-ok
	_duck_ticks = ticks
	var scene := get_tree().current_scene
	if scene != null and map != null and not _music_held:
		var key = map.scene_music.get(scene.scene_file_path)
		if key != null:
			play_music(_music_override if _music_override != &"" else StringName(key))


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		_wire_button(node)


func _wire_tree(node: Node) -> void:
	if node is BaseButton:
		_wire_button(node)
	for child in node.get_children():
		_wire_tree(child)


func _wire_button(button: BaseButton) -> void:
	var on_press := _on_button_pressed.bind(button)
	if button.pressed.is_connected(on_press):
		return
	button.pressed.connect(on_press)
	button.mouse_entered.connect(play_sfx.bind(&"ui_hover"))


func _on_button_pressed(button: BaseButton) -> void:
	if button.get_meta("silent_press", false):
		return  # its owner plays its own sound
	var back := map != null and String(button.name) in map.back_button_names
	play_sfx(&"ui_back" if back else &"ui_click")
