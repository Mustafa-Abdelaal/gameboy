class_name BattleClock
extends Node
## The only code that writes Engine.time_scale and AudioServer.playback_speed_scale (spec 07).
## A party ultimate's short or skipped version adds its own rate (set_cinematic), which sound ignores too.
## The factors multiply: slow motion (a debug step list from the presentation config), speed
## (autoplay's fast mode, later 2x), pause (0 or 1) and a short timed punch of slow motion (a shield
## break). Sound follows all but the punch, so sync can be judged slowly and the break keeps its bang.
## Single-step: while paused, step() lets exactly one frame of game time (1 / FPS s) pass.
## The maths is in the static functions so it runs headless in tests.

## What the clock last wrote, for the corner label.
signal changed

## Game seconds one single-step lets through: one frame at the beat sheet's frame rate.
const STEP_SECONDS := 1.0 / FeedbackLibrary.FPS
## Audio's playback speed must stay above 0, so a pause asks for this much.
const MIN_AUDIO_SCALE := 0.001  # tune-ok

## The slow-motion factors the key cycles through (content: battle_presentation.tres), first = normal.
var slow_steps := PackedFloat32Array([1.0])  # tune-ok
var _slow_index := 0
var _speed := 1.0
var _paused := false
var _step_left := 0.0  # game seconds of an ongoing single-step
var _punch := 1.0  # tune-ok
var _cinematic := 1.0  # tune-ok
var _punch_left := 0.0  # game seconds the punch still holds
var _punch_number := 0  # counts the punches; the running one has this number
var _last_real := 0.016  # tune-ok


## The combined factor of the three.
static func combine(slow: float, speed: float, paused: bool) -> float:
	return 0.0 if paused else maxf(slow, 0.0) * maxf(speed, 0.0)


## The next index when cycling `count` slow-motion steps.
static func next_index(index: int, count: int) -> int:
	return (index + 1) % maxi(count, 1)


## Time scale for the next frame of a single-step: the full unpaused factor, but never more than
## what is left of the step in game time (`left` game seconds, frames last `real` real seconds).
static func step_scale(unpaused_factor: float, left: float, real: float) -> float:
	if left <= 0.0 or real <= 0.0:
		return 0.0
	return minf(unpaused_factor, left / real)


## Text of the corner label for a factor set: "" at normal speed, "PAUSED", or e.g. "0.25x".
static func label_text(slow: float, speed: float, paused: bool) -> String:
	if paused:
		return "PAUSED"
	var f := combine(slow, speed, false)
	if is_equal_approx(f, 1.0):
		return ""
	return "%sx" % String.num(f, 2)  # tune-ok


## Only writes the time scale when the factor changes: this runs on every wave start, and must not
## undo a time scale someone else set (the tests run the battle fast).
func configure(steps: PackedFloat32Array) -> void:
	if steps.is_empty():
		return
	var before := slow_factor()
	slow_steps = steps
	_slow_index = mini(_slow_index, steps.size() - 1)
	if not is_equal_approx(slow_factor(), before):
		_apply()


func slow_factor() -> float:
	return slow_steps[_slow_index]


func is_paused() -> bool:
	return _paused


func set_speed(value: float) -> void:
	_speed = value
	_apply()


func cycle_slow() -> void:
	_slow_index = next_index(_slow_index, slow_steps.size())
	_apply()


func set_paused(on: bool) -> void:
	_paused = on
	_step_left = 0.0
	_apply()


func toggle_pause() -> void:
	set_paused(not _paused)


## Slow motion by `factor` (above 0) for `seconds` of game time, then back by itself. A second punch
## replaces the first; the debug slow, speed and pause factors stay as they are.
## Returns its number, so whoever started it can end that one only (`end_punch_of`); 0 = none started.
func punch(factor: float, seconds: float) -> int:
	if factor <= 0.0 or seconds <= 0.0:
		return 0
	_punch = factor
	_punch_left = seconds
	_punch_number += 1
	_apply()
	return _punch_number


## Drops a running punch (a new fight, a restart).
func end_punch() -> void:
	if _punch_left <= 0.0:
		return
	_punch = 1.0
	_punch_left = 0.0
	_apply()


## Drops the punch `number`, unless a newer one has replaced it.
func end_punch_of(number: int) -> void:
	if number == _punch_number:
		end_punch()


func is_punching() -> bool:
	return _punch_left > 0.0


## Runs the game `rate` times as fast (an ultimate's short or skipped version; 1 = back to normal).
## Sound keeps its own pace.
func set_cinematic(rate: float) -> void:
	_cinematic = rate if rate > 0.0 else 1.0
	_apply()


## While paused: let one frame of game time through, then pause again.
func step() -> void:
	if not _paused:
		return
	_step_left = STEP_SECONDS
	_write(step_scale(_unpaused(), _step_left, _last_real))


## Everything back to 1: normal speed, no pause, no slow motion. Called when the battle is left.
func reset() -> void:
	_slow_index = 0
	_speed = 1.0
	_paused = false
	_step_left = 0.0
	_punch = 1.0
	_punch_left = 0.0
	_cinematic = 1.0
	_apply()


func label() -> String:
	return label_text(slow_factor(), _speed, _paused)


func _process(delta: float) -> void:
	var scale := Engine.time_scale
	if scale > 0.0:
		_last_real = delta / scale
	if _punch_left > 0.0:
		_punch_left -= delta
		if _punch_left <= 0.0:
			_punch = 1.0
			_punch_left = 0.0
			if _step_left <= 0.0:  # a single-step writes its own scale below
				_apply()
	if _step_left > 0.0:
		_step_left -= delta
		if _step_left <= 0.0001:  # tune-ok
			_step_left = 0.0
			_write(0.0)
		else:
			_write(step_scale(_unpaused(), _step_left, _last_real))


func _exit_tree() -> void:
	reset()


func _apply() -> void:
	_write(0.0 if _paused else _unpaused())
	changed.emit()


func _unpaused() -> float:
	return combine(slow_factor() * _punch * _cinematic, _speed, false)


func _write(factor: float) -> void:
	Engine.time_scale = factor
	AudioServer.playback_speed_scale = maxf(factor / (_punch * _cinematic), MIN_AUDIO_SCALE)
