class_name TurnRail
extends Control
## The turn order down the left edge, like Honkai: Star Rail: the unit that acts now is a big
## highlighted portrait on top, the next ones follow. When the order changes the portraits slide
## to their new places (the unit that just acted glides to the back); portraits that fall out of
## the list fade away and new ones fade in at the bottom. Entries are matched by unit and by how
## many times that unit appeared above (a fast unit can show twice). Each entry shows its action value.

var _hud: HudConfig
var _config: BattlePresentationConfig
var _entries: Dictionary = {}  # token -> TurnEntry
var _title: Label
var _compact := false


func setup(hud: HudConfig, config: BattlePresentationConfig) -> void:
	_hud = hud
	_config = config
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = HudKit.label(hud, hud.rail_title, hud.rail_title_font_size, hud.dim_text_color)
	add_child(_title)


## Portraits only (an enemy turn: the full chips would cover the leftmost hero).
func set_compact(on: bool) -> void:
	_compact = on
	_title.visible = not on
	for entry: TurnEntry in _entries.values():
		entry.compact = on


## `waits[i]` is the action value of `order[i]` (TurnTimes.of).
func refresh(order: Array[Combatant], waits: PackedFloat32Array) -> void:
	var seen: Dictionary = {}
	var wanted: Array[String] = []
	for unit in order:
		var count: int = seen.get(unit.key, 0)
		seen[unit.key] = count + 1
		wanted.append("%s#%d" % [unit.key, count])
	# Entries no longer in the list leave upward.
	for token: String in _entries.keys():
		if not wanted.has(token):
			var gone: TurnEntry = _entries[token]
			_entries.erase(token)
			var out := gone.create_tween().set_parallel()
			out.tween_property(gone, "modulate:a", 0.0, _hud.rail_slide_time * 0.6)  # tune-ok
			out.tween_property(gone, "position:y", gone.position.y - _hud.rail_icon_size, _hud.rail_slide_time)
			out.chain().tween_callback(gone.queue_free)
	var y := _title.get_combined_minimum_size().y + _hud.rail_gap
	for i in order.size():
		var token := wanted[i]
		var current := i == 0
		var target_size := _hud.rail_current_size if current else _hud.rail_icon_size
		var target := Vector2(0.0, y)  # tune-ok
		var entry: TurnEntry = _entries.get(token)
		var fresh := entry == null
		if fresh:
			entry = TurnEntry.new()
			add_child(entry)
			entry.setup(order[i], _hud, _config)
			entry.compact = _compact
			entry.square = target_size
			entry.position = target + Vector2(0, _hud.rail_icon_size)
			entry.modulate.a = 0.0
			_entries[token] = entry
		entry.set_current(current)
		entry.set_wait(waits[i])
		var alpha := _hud.rail_back_alpha if order[i].in_back_row else 1.0
		if entry.has_meta(&"move_tween"):
			(entry.get_meta(&"move_tween") as Tween).kill()  # one slide at a time, or two tweens fight and tiles overlap
		var tween := entry.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		entry.set_meta(&"move_tween", tween)
		tween.tween_property(entry, "position", target, _hud.rail_slide_time)
		tween.tween_property(entry, "square", target_size, _hud.rail_slide_time)
		tween.tween_property(entry, "modulate:a", alpha, _hud.rail_slide_time)
		y += target_size + _hud.rail_gap
	custom_minimum_size = Vector2(_hud.rail_chip_width, y)


func clear() -> void:
	for entry: TurnEntry in _entries.values():
		entry.queue_free()
	_entries.clear()


func entry_count() -> int:
	return _entries.size()
