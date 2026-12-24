class_name ArenaJolt
extends Node
## The arena shakes (a `jolt` cue): the floor drops and slides a little, the lamps, blocks and rings around it jump
## and lean, each in its own time, and the camera shakes with them. The light itself never flickers. Every node goes
## back to exactly where it stood. Numbers: StageCueConfig, content/presentation/stage_cues.tres.

## True when the player skips: the arena stands still at once.
var skipped := Callable()
## Called with the camera's trauma every frame of a jolt.
var shake_camera := Callable()

var _config: StageCueConfig
var _strength := 0.0
var _seconds := 0.0
var _t := 0.0
var _rest: Dictionary[Node3D, Transform3D] = {}
var _floors: Array[Node3D] = []


## Shakes `floors` (they never rise, so nobody's feet sink in) and `things` for `seconds`. A jolt that runs is replaced.
func start(config: StageCueConfig, strength: float, seconds: float, floors: Array[Node3D], things: Array[Node3D]) -> void:
	stop()
	_config = config
	_strength = strength
	_seconds = seconds
	_t = 0.0
	_floors = floors
	for node in floors + things:
		_rest[node] = node.transform
	_show()


func is_running() -> bool:
	return _seconds > 0.0


func stop() -> void:
	_seconds = 0.0
	for node: Variant in _rest.keys():
		if is_instance_valid(node):
			(node as Node3D).transform = _rest[node]
	_rest.clear()
	_floors = []


## How hard it shakes now, 0 when it is over.
func level() -> float:
	return _strength * maxf(_config.jolt_curve.sample_baked(_t / _seconds), 0.0) if is_running() and _t < _seconds else 0.0


func _process(delta: float) -> void:
	if not is_running():
		return
	_t += delta
	if _t >= _seconds or skipped.is_valid() and skipped.call():
		stop()
		return
	_show()


func _show() -> void:
	var now := level()
	if shake_camera.is_valid():
		shake_camera.call(now * _config.jolt_camera)
	var i := 0
	for node: Variant in _rest.keys():
		i += 1
		if not is_instance_valid(node):
			continue
		var rest: Transform3D = _rest[node]
		var beat := TAU * _config.jolt_per_second * _t + i * 2.4  # each thing in its own time  # tune-ok
		if _floors.has(node):
			var way := Vector3(sin(beat), -absf(sin(beat * 1.3)), cos(beat * 0.9))  # tune-ok
			(node as Node3D).transform = rest.translated(way * _config.jolt_floor_metres * now)
		else:
			var lean := deg_to_rad(_config.jolt_prop_degrees * now) * sin(beat * 0.7)  # tune-ok
			var up := Vector3.UP * absf(sin(beat * 0.5)) * _config.jolt_prop_metres * now  # tune-ok
			(node as Node3D).transform = Transform3D(rest.basis * Basis(Vector3.RIGHT if i % 2 == 0 else Vector3.BACK, lean), rest.origin + up)  # tune-ok
