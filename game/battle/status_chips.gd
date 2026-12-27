class_name StatusChips
extends HBoxContainer
## A row of small chips, one per status the player has SEEN land on a unit.
## The sim runs ahead of the playback, so this keeps its own copy of each
## status (stacks, turns, shield) and changes it only from events as they
## are played back, never from the live `unit.status_list()`.

var _config: BattlePresentationConfig
var _font_size := 0
## Over an enemy's head the row is short: at most this many icons, then "+N", and no turn count. 0 = no limit.
var _most := 0
## ActiveStatus (identity) -> {effect, stacks, turns, shield}
var _shown: Dictionary = {}


func setup(config: BattlePresentationConfig, small := false, most := 0) -> void:
	_config = config
	_most = most
	_font_size = config.chip_font_size_small if small else config.chip_font_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", config.chip_spacing)
	custom_minimum_size = Vector2(0, config.chip_row_height)
	alignment = BoxContainer.ALIGNMENT_CENTER


## Feeds one played-back event; ignores events that are not about statuses.
func on_event(ev: BattleEvent) -> void:
	match ev.type:
		BattleEvent.Type.STATUS_APPLIED:
			_shown[ev.status] = {"effect": ev.status.effect, "stacks": ev.amount, "turns": ev.value, "shield": ev.pool}
		BattleEvent.Type.STATUS_TICKED:
			if _shown.has(ev.status):
				_shown[ev.status]["turns"] = ev.value
		BattleEvent.Type.STATUS_EXPIRED:
			_shown.erase(ev.status)
		BattleEvent.Type.SHIELD_ABSORBED:
			if _shown.has(ev.status):
				_shown[ev.status]["shield"] = ev.value
		_:
			return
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
		if _most > 0 and get_child_count() >= _most:
			add_child(_make_chip("+%d" % (_shown.size() - _most), true))
			break
		var info: Dictionary = _shown[key]
		var effect: StatusEffect = info["effect"]
		var text := effect.chip_text()
		if effect is ShieldEffect:
			if _most == 0:
				text += " %d" % info["shield"]
		else:
			if info["stacks"] > 1:
				text += " x%d" % info["stacks"]
			if _most == 0:
				text += " %dt" % info["turns"]
		add_child(_make_chip(text, effect.good))


func _make_chip(text: String, good: bool) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = _config.status_good_color if good else _config.status_bad_color
	box.set_corner_radius_all(4)  # tune-ok
	box.content_margin_left = 4  # tune-ok
	box.content_margin_right = 4  # tune-ok
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	chip.add_theme_stylebox_override("panel", box)
	if _most > 0:
		chip.custom_minimum_size = Vector2.ONE * _config.hud.enemy_status_size
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", _font_size)
	label.add_theme_color_override("font_color", _config.status_text_color)
	chip.add_child(label)
	return chip
