class_name StatusChips
extends HBoxContainer
## The one row of status icons, shared by the hero cards, the enemy plates and the target plate: a drawn
## picture per kind of status, the turns left in its corner, and "+2" when there are more than fit.
## The sim runs ahead of the playback, so on cards and plates this keeps its own copy of each status
## (stacks, turns) and changes it only from events as they are played back. The target plate, shown only
## while the player chooses, fills it from the unit with show_list().

var _config: BattlePresentationConfig
var _side := 0.0
var _most := 0
## ActiveStatus (identity) -> {effect, stacks, turns}; turns 0 = no number (a weapon's lasting status).
var _shown: Dictionary = {}


## `side` is one icon's width and height, `most` how many are drawn before "+N".
func setup(config: BattlePresentationConfig, side: float, most: int) -> void:
	_config = config
	_side = side
	_most = most
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", config.chip_spacing)
	custom_minimum_size = Vector2(0, side)
	alignment = BoxContainer.ALIGNMENT_CENTER


## Feeds one played-back event; ignores events that are not about statuses.
func on_event(ev: BattleEvent) -> void:
	match ev.type:
		BattleEvent.Type.STATUS_APPLIED:
			_shown[ev.status] = {"effect": ev.status.effect, "stacks": ev.amount, "turns": ev.value}
		BattleEvent.Type.STATUS_TICKED:
			if _shown.has(ev.status):
				_shown[ev.status]["turns"] = ev.value
		BattleEvent.Type.STATUS_EXPIRED:
			_shown.erase(ev.status)
		_:
			return
	_rebuild()


## Shows exactly these statuses, as they are now.
func show_list(statuses: Array[ActiveStatus]) -> void:
	_shown.clear()
	for status in statuses:
		_shown[status] = {"effect": status.effect, "stacks": status.stacks, "turns": 0 if status.permanent else status.turns_left}
	_rebuild()


func clear_all() -> void:
	_shown.clear()
	_rebuild()


func chip_count() -> int:
	return _shown.size()


func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for key in _shown:
		if get_child_count() >= _most:
			var more := StatusIcon.new()
			more.setup(_config, _side, null, 1, 0, "+%d" % (_shown.size() - _most))
			add_child(more)
			break
		var info: Dictionary = _shown[key]
		var icon := StatusIcon.new()
		icon.setup(_config, _side, info["effect"], info["stacks"], info["turns"])
		add_child(icon)
