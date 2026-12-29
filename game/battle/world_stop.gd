class_name WorldStop
extends Node
## Stopped time (the `world_stop` cue): every fighter but the attacker (whose companion runs on his clock) stands
## still, the stage too, effects hang in the air, the picture turns grey, and what the blows do to the others waits.
## release() lets all of it go at once. Presentation only: the rules worked everything out long before.
## Made and driven by CuePlayer; numbers: WorldStopConfig.

## What a blow does to the body it hits. A stopped body cannot do it, so it always waits; of several only the last shows.
const ON_BODY: Array[StringName] = [&"hitstop", &"flash", &"react"]

## The meta an effect node carries: how many seconds it lives (EffectsPlayer writes it).
const LIFE: StringName = &"effect_life"

## Events that change a number or a bar of their target. They wait with the hits, in the order they came.
const BAR_EVENTS := [
	BattleEvent.Type.DAMAGE_DEALT, BattleEvent.Type.HEALED, BattleEvent.Type.SHIELD_ABSORBED,
	BattleEvent.Type.LAYER_LOST, BattleEvent.Type.STATUS_APPLIED, BattleEvent.Type.STATUS_EXPIRED,
]

## Returns true when nobody watches any more (the skip button, fast autoplay): time runs on at once.
var hurried := Callable()

var _b  # the battle
var _data: WorldStopConfig
var _on := false
var _holds_hits := false
var _halted := {}  # Node -> its process mode before
var _young: Array[Dictionary] = []  # {node, age}: effects that still open before they hang
var _held: Array[Dictionary] = []  # {kind, view, show}, in the order the blows came
var _grey := 0.0  # 0 = full colour, 1 = as grey as WorldStopConfig says


func setup(battle) -> void:
	_b = battle


func is_on() -> bool:
	return _on


## Time stops for everyone but `actor`. `holds_hits`: numbers and bars wait too, not only what the bodies do.
func start(actor: CombatantView, holds_hits: bool) -> void:
	if _on or _b.config.world_stop == null:
		return
	_data = _b.config.world_stop
	_on = true
	_holds_hits = holds_hits
	for view in _b.views.values():
		if is_instance_valid(view) and view != actor:
			view.set_stopped(true)
	_halt(_b._stage_root)
	for node in _b.fx.get_children():
		if _is_effect(node):
			_halt(node)
	_b.fx.child_entered_tree.connect(_on_effect)


## Keeps `show`, what a blow does to `view`, for later. False = time runs for it, so the caller shows it now.
func hold(kind: StringName, view: CombatantView, show: Callable) -> bool:
	if not _on or view == null or not view.is_stopped() or not (_holds_hits or ON_BODY.has(kind)):
		return false
	_held.append({"kind": kind, "view": view, "show": show})
	return true


## Time runs on: bodies, stage and effects go on where they stood and everything held shows, in its order.
## `broken_off` = the move was cut short: only the numbers and bars still count. Harmless when time runs.
func release(broken_off := false) -> void:
	if not _on:
		return
	_on = false
	_b.fx.child_entered_tree.disconnect(_on_effect)
	_young.clear()
	for view in _b.views.values():
		if is_instance_valid(view):
			view.set_stopped(false)
	for node in _halted:
		if is_instance_valid(node):
			node.process_mode = _halted[node]
	_halted.clear()
	var held := _held
	_held = []
	var last := {}  # [kind, view] -> index of the last one
	for i in held.size():
		last[[held[i]["kind"], held[i]["view"]]] = i
	for i in held.size():
		var on_body := ON_BODY.has(held[i]["kind"])
		if on_body and (broken_off or last[[held[i]["kind"], held[i]["view"]]] != i or not is_instance_valid(held[i]["view"])):
			continue
		held[i]["show"].call()


## The move is broken off: time runs and the colour is back at once.
func cut() -> void:
	release(true)
	if _grey > 0.0:
		_grey = 0.0
		_b.lighting.set_grey(0.0)


## How many seconds an effect that lives `life` seconds (0 = not known) plays before it hangs.
func opens_for(life: float) -> float:
	return minf(life * _data.hang_share, _data.hang_after_seconds) if life > 0.0 else _data.hang_after_seconds


func _process(delta: float) -> void:
	if _on and hurried.is_valid() and hurried.call():
		release()
	if _on:
		_age_effects(delta)
	if _on or _grey > 0.0:
		var seconds := _data.grey_seconds if _on else _data.colour_back_seconds
		_grey = move_toward(_grey, 1.0 if _on else 0.0, delta / seconds if seconds > 0.0 else 1.0)
		_b.lighting.set_grey(_grey * _data.grey_share)


## Halts each young effect before the frame that would take it past its time, but never before its first one.
func _age_effects(delta: float) -> void:
	for i in range(_young.size() - 1, -1, -1):
		var node = _young[i]["node"]
		if not is_instance_valid(node):
			_young.remove_at(i)
			continue
		var age: float = _young[i]["age"]
		if age > 0.0 and age + delta > opens_for(_life_of(node)):
			_halt(node)
			_young.remove_at(i)
		else:
			_young[i]["age"] = age + delta


func _life_of(node: Node) -> float:
	if node is SceneFx and node.look != null:
		return node.look.total_time() * node.life_scale
	return node.get_meta(LIFE, 0.0)


func _on_effect(node: Node) -> void:
	if _is_effect(node):
		_young.append({"node": node, "age": 0.0})


## The camera, the screen layers and the warm-up are children of the effects player too; they are no effects.
func _is_effect(node: Node) -> bool:
	return node is Node3D and not node is EffectsPlayer and not node is Camera3D


func _halt(node: Node) -> void:
	if node == null or _halted.has(node):
		return
	_halted[node] = node.process_mode
	node.process_mode = Node.PROCESS_MODE_DISABLED
