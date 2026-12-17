extends Node
## Logs what one hero's ultimate does, frame by frame, in the rehearsal battle (D02 proof that the
## move changed nothing). Run it at a fixed 30 fps so every run counts the same frames:
##   tools/godot.sh headless --fixed-fps 30 res://tools/measure_ultimate.tscn -- --hero=ashbrand > out.txt
##   python3 -I tools/compare_ultimate.py before.txt after.txt
## `--fast` plays it the way autoplay does (no opening, no hit-stop), at normal speed so frames still count.
## `--targets=3` puts that many training dummies in the battle.
## It runs as a scene (not --script) because the Content autoload must exist when the battle compiles.
## The log says, in frames since the ultimate was asked for: every damage number (the moment a hit
## lands), every sound (names come from the audio hub's own log lines), the action banner, the
## ultimate's dim and its speed lines, the name banner, the zoom, the camera, the music volume, the hero's
## walk, the impact frame, every jump of the camera shake with its strength, the effects added to the scene, and the total length (last change seen).
## It reads the battle at the start of every frame, so a change made by a timer, a tween or a cue all count in the
## same frame. It only reads the battle; the numbers it prints are what the game did.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const FPS := 30.0  # tune-ok
const MAX_FRAMES := 900  # tune-ok
const SETTLE_FRAMES := 30  # tune-ok
const QUIET_FRAMES := 120  # tune-ok
const EPS := 0.00001  # tune-ok

var _battle: Node3D
var _hub: AudioHub
var _start := 0
var _last_change := 0
var _lines: PackedStringArray = []
var _seen_numbers: Dictionary = {}
var _fx_children := 0
var _plays := 0
var _trauma := 0.0
var _fast := false
var _bools: Dictionary = {}  # name -> last value
var _moving: Dictionary = {}  # name -> {last, moving}
var _crossed: Dictionary = {}  # name -> highest threshold index reached


func _ready() -> void:
	var hero := &"ashbrand"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hero="):
			hero = StringName(arg.trim_prefix("--hero="))
		elif arg == "--fast":
			_fast = true
		elif arg.begins_with("--targets="):
			var enemies := Content.registry.encounter(&"rehearsal").enemies  # only in memory, never saved
			while enemies.size() < int(arg.trim_prefix("--targets=")):
				enemies.append(enemies[0])
	RunSetup.rehearse_hero = hero
	_battle = load(BATTLE_SCENE).instantiate()
	get_tree().root.add_child.call_deferred(_battle)
	_run(hero)


func _run(hero: StringName) -> void:
	var waited := 0
	while waited < MAX_FRAMES and (_battle.sim == null or _battle.views.is_empty()):
		await get_tree().process_frame
		waited += 1
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	_hub = _battle._hub
	AudioHub.log_plays = true
	for entry in _hub.map.sounds:
		entry.cooldown = 0.0  # cooldowns count real time, so which sound gets skipped would differ per run
	# The flash limiter counts real time too, and a headless run is faster or slower than real time.
	FlashLimiter.clock = func() -> int: return int(Engine.get_process_frames() * 1000.0 / FPS)  # tune-ok
	_start = Engine.get_process_frames()
	_fx_children = _battle.fx.get_child_count()
	_plays = AudioHub.play_count
	_seen_numbers.clear()
	for label in _battle._number_layer.get_children():
		_seen_numbers[label.get_instance_id()] = true
	print("hero ", hero, " fps ", FPS)
	get_tree().process_frame.connect(_poll)
	if _fast:  # a replay would switch it off again, so fire the move in the battle that is already there
		_battle.autoplay_time_scale = 1.0  # tune-ok
		_battle._set_fast(true)
		_battle._rehearsal_fire("ultimate")
	else:
		_battle._rehearsal_run("ultimate")
	_battle._director.set_sway(false)  # after the replay, which switches it on: the idle drift never ends
	var frames := 0
	while frames < MAX_FRAMES and Engine.get_process_frames() - _last_change_frame() < QUIET_FRAMES:
		await get_tree().process_frame
		frames += 1
	get_tree().process_frame.disconnect(_poll)
	print("total ", _last_change - _start, " frames (", snappedf(float(_last_change - _start) / FPS, 0.001), " s)")
	get_tree().quit(0)


func _last_change_frame() -> int:
	return maxi(_last_change, _start)


func _now() -> int:
	return Engine.get_process_frames() - _start


func _log(what: String) -> void:
	_last_change = Engine.get_process_frames()
	print("@%d %s" % [_now(), what])


## Logs a change of a true/false value, once per change.
func _flag(key: String, value: bool) -> void:
	if _bools.get(key, false) != value:
		_bools[key] = value
		_log("%s %s" % [key, "on" if value else "off"])


## Logs when a number starts changing and when it stops.
func _motion(key: String, value: float) -> void:
	var state: Dictionary = _moving.get(key, {"last": value, "moving": false})
	var changed := absf(value - float(state["last"])) > EPS
	if changed and not state["moving"]:
		_log("%s starts" % key)
	elif not changed and state["moving"]:
		_log("%s stops" % key)
	state["moving"] = changed
	state["last"] = value
	_moving[key] = state


## Logs the first frame a value goes above each threshold, rising, and below it again, falling.
func _levels(key: String, value: float, thresholds: Array[float]) -> void:
	var reached := 0
	for t in thresholds:
		if value >= t:
			reached += 1
	var before: int = _crossed.get(key, 0)
	if reached != before:
		_log("%s %s %d/%d" % [key, "up" if reached > before else "down", reached, thresholds.size()])
		_crossed[key] = reached


func _poll() -> void:
	var b := _battle
	var fx: EffectsPlayer = b.fx
	for label: Label in b._number_layer.get_children():
		if not _seen_numbers.has(label.get_instance_id()):
			_seen_numbers[label.get_instance_id()] = true
			_log("number %s" % label.text)
	if AudioHub.play_count != _plays:
		var count := AudioHub.play_count - _plays
		_plays = AudioHub.play_count
		_log("sound x%d" % count)
	var children := fx.get_child_count()
	if children > _fx_children:
		_log("fx added %d" % (children - _fx_children))
	_fx_children = children
	_flag("action banner", b._banner.visible)
	_flag("dim and lines", fx._cine_rect.visible)
	_flag("name banner", fx._banner_bar.visible)
	_flag("speed lines", fx._lines_rect.visible)
	_flag("screen flash", fx._flash_rect.color.a > 0.01)
	_flag("impact frame", b._impact.is_showing())
	var amount = (fx._cine_rect.material as ShaderMaterial).get_shader_parameter("amount")
	_levels("dim amount", float(amount) if amount != null else 0.0, [0.01, 0.5, 0.999])
	_motion("name banner x", fx._banner_bar.position.x)
	var trauma: float = b._director.trauma()
	if trauma > _trauma + EPS:
		_log("shake up to %.3f" % trauma)
	_trauma = trauma
	_motion("zoom", b._director.zoom)
	_motion("camera x", b._camera.global_position.x + b._camera.global_position.z)
	_motion("camera fov", b._camera.fov)
	_motion("camera turn", b._camera.global_rotation.x + b._camera.global_rotation.y + b._camera.global_rotation.z)
	var music := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioHub.MUSIC_BUS))
	_motion("music volume", music)
	_flag("music ducked", _hub._ducked)
	var hero: Node3D = b.views[b.sim.party[0].key]
	_motion("hero walk", hero.position.x + hero.position.z)
	_flag("hud hidden", not b.hud.visible)
