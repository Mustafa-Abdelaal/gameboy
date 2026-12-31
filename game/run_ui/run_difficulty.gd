class_name RunDifficultyScreen
extends RunScreen
## Pick Short / Normal / Long (labels and node counts from content/run/run.tres), then the squad.
## On the right, the highlighted length: an example of its map, the boss and the starting gold, all read
## from the content files. A locked length shows a lock and cannot be picked.

var _cfg: HubPresentationConfig
var _name: Label
var _lock_row: HBoxContainer
var _lock_text: Label
var _map: MapPreview


func _needs_run() -> bool:
	return false


func _back_scene() -> String:
	return RunSession.MENU_SCENE


func _build() -> void:
	_cfg = Content.registry.hub_presentation()
	var config := Content.registry.run_config()
	var profile := RunSession.get_profile()
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", _cfg.length_margin)
	_root.add_child(split)
	var column := MarginContainer.new()  # down the left, as on the main menu
	column.add_theme_constant_override("margin_left", _cfg.length_margin)
	split.add_child(column)
	var highlight := UiHighlight.new()  # the one gold bar, behind the list
	column.add_child(highlight)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", _cfg.pick_gap)
	column.add_child(box)
	_build_panel(split, config)
	var entries: Array[Button] = []
	box.add_child(_label("Choose the run length", _cfg.length_title_size))
	var hint := _label("A longer run has more stops before the boss.", _cfg.length_hint_size)
	hint.theme_type_variation = &"CaptionLabel"
	box.add_child(hint)
	var first: Button
	for d in config.difficulties:
		var open := profile.difficulty_unlocked(d)
		var text := "%s  (about %d stops)" % [d.display_name, RunMap.expected_stops(config, d.node_count)]
		if not open:
			text += "\nLocked: win %s first" % config.difficulty(d.unlock_requires).display_name
		var b := _button(text, _cfg.title_font_size if open else _cfg.body_font_size,
				_cfg.length_entry_size if open else _cfg.length_locked_size)
		_as_entry(b, entries)
		if open:
			b.remove_theme_font_size_override("font_size")  # the list's own size
		else:
			_add_lock(b)
		b.disabled = not open
		b.name = "Pick_" + str(d.id)
		b.pressed.connect(_pick.bind(d.id))
		b.focus_entered.connect(_show.bind(d))
		b.mouse_entered.connect(_show.bind(d))
		box.add_child(b)
		if first == null:
			first = b
	var back := _button("Back", _cfg.title_font_size, _cfg.length_entry_size)
	_as_entry(back, entries)
	back.remove_theme_font_size_override("font_size")
	back.pressed.connect(func() -> void: _go(RunSession.MENU_SCENE))
	box.add_child(back)
	highlight.track(entries)
	UiNav.keep_focus(entries)
	first.grab_focus()
	UiFx.stagger(box)


func _build_panel(into: Control, config: RunConfig) -> void:
	var panel := PanelContainer.new()
	var look := TeamSelectConfig.get_config().panel_box(TeamSelectConfig.get_config().panel_border, 0)
	look.set_content_margin_all(_cfg.length_panel_padding)
	panel.add_theme_stylebox_override("panel", look)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	into.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", _cfg.pick_gap)
	panel.add_child(box)
	_name = _label("", _cfg.message_font_size)
	_name.name = "PreviewName"
	box.add_child(_name)
	_lock_row = HBoxContainer.new()
	_lock_row.name = "PreviewLock"
	_lock_row.add_theme_constant_override("separation", _cfg.pick_gap)
	var lock := Padlock.new(_cfg.length_lock_side, _cfg.gold_color)
	lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lock_row.add_child(lock)
	_lock_text = _label("", _cfg.body_font_size)
	_lock_row.add_child(_lock_text)
	box.add_child(_lock_row)
	_map = MapPreview.new(_cfg)
	box.add_child(_map)
	var legend := HBoxContainer.new()
	legend.add_theme_constant_override("separation", _cfg.pick_gap)
	var kinds := ["Easy fight", "Hard fight", "Reward", "Boss"]
	for i in mini(kinds.size(), _cfg.length_kind_colors.size()):
		var key := _label("■ " + kinds[i], _cfg.length_hint_size)
		key.add_theme_color_override("font_color", _cfg.length_kind_colors[i])
		legend.add_child(key)
	box.add_child(legend)
	var example := _label("An example map. Every run draws a new one.", _cfg.length_hint_size)
	example.theme_type_variation = &"CaptionLabel"
	box.add_child(example)
	var bosses := PackedStringArray()
	for boss in config.bosses:
		bosses.append(boss.display_name)
	var boss_line := _label("Boss: " + " or ".join(bosses), _cfg.title_font_size)
	boss_line.name = "Boss"
	boss_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(boss_line)
	var gold := _label("You start with %d gold" % config.gold_start, _cfg.title_font_size)
	gold.name = "Gold"
	gold.add_theme_color_override("font_color", _cfg.gold_color)
	box.add_child(gold)


func _show(d: RunDifficulty) -> void:
	var config := Content.registry.run_config()
	var open := RunSession.get_profile().difficulty_unlocked(d)
	_name.text = "%s run - about %d stops" % [d.display_name, RunMap.expected_stops(config, d.node_count)]
	_lock_row.visible = not open
	if not open:
		_lock_text.text = "Locked: win a %s run first" % config.difficulty(d.unlock_requires).display_name
	_map.show_map(RunMap.generate(config, d.node_count, _cfg.length_map_seed), open)


## A padlock at the right end of a locked entry.
func _add_lock(button: Button) -> void:
	var lock := Padlock.new(_cfg.length_lock_side, UiStyle.get_style().text_dim)
	lock.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	lock.offset_left = -_cfg.length_lock_side - _cfg.pick_gap
	lock.offset_right = -_cfg.pick_gap
	lock.offset_top = -_cfg.length_lock_side / 2.0  # tune-ok
	lock.offset_bottom = _cfg.length_lock_side / 2.0  # tune-ok
	button.add_child(lock)
	# The gold bar is behind the chosen entry: its dim words turn dark like the others'.
	button.focus_entered.connect(func() -> void:
		button.add_theme_color_override("font_disabled_color", UiStyle.get_style().highlight_text)
		lock.set_color(UiStyle.get_style().highlight_text))
	button.focus_exited.connect(func() -> void:
		button.remove_theme_color_override("font_disabled_color")
		lock.set_color(UiStyle.get_style().text_dim))


func _as_entry(b: Button, entries: Array[Button]) -> void:
	b.theme_type_variation = &"MenuEntry"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	entries.append(b)


func _pick(id: StringName) -> void:
	if RunSession.auto:  # smoke test: no squad pick, random heroes
		RunSession.start(id)
		_go(RunSession.MAP_SCENE)
		return
	RunSession.pending_difficulty = id
	_go(RunSession.SQUAD_SCENE)


func _auto_step() -> void:
	_pick(&"short")


## A padlock drawn from a box and a bow, so it needs no picture.
class Padlock extends Control:
	var _color: Color

	func _init(side: float, color: Color) -> void:
		custom_minimum_size = Vector2.ONE * side
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_color = color

	func set_color(color: Color) -> void:
		_color = color
		queue_redraw()

	func _draw() -> void:
		var side := custom_minimum_size.x
		var bow := Vector2(side / 2.0, side * 0.4)  # tune-ok: the padlock's shape
		draw_arc(bow, side * 0.24, PI, TAU, 16, _color, side * 0.11, true)  # tune-ok
		draw_rect(Rect2(side * 0.14, side * 0.4, side * 0.72, side * 0.56), _color)  # tune-ok


## The map of a run drawn small: one column per layer, a dot per node, the boss at the right end.
class MapPreview extends Control:
	var _cfg: HubPresentationConfig
	var _map: RunMap

	func _init(config: HubPresentationConfig) -> void:
		_cfg = config
		name = "Map"
		custom_minimum_size.y = config.length_map_height

	func show_map(map: RunMap, open: bool) -> void:
		_map = map
		modulate.a = 1.0 if open else 0.45  # tune-ok: a locked map is faded
		queue_redraw()

	## Where each node sits, by node id.
	func points() -> Dictionary:
		var out := {}
		if _map == null:
			return out
		var rows := 1
		for layer: Array in _map.layers:
			rows = maxi(rows, layer.size())
		var edge := _cfg.length_boss_node_size / 2.0  # tune-ok
		var step_x := (size.x - edge * 2.0) / maxf(_map.layers.size() - 1, 1)
		var step_y := size.y / rows
		for i in _map.layers.size():
			var layer: Array = _map.layers[i]
			for j in layer.size():
				out[layer[j]] = Vector2(edge + i * step_x, size.y / 2.0 + (j - (layer.size() - 1) / 2.0) * step_y)  # tune-ok
		return out

	func _draw() -> void:
		var at := points()
		for id: int in at:
			for next in _map.node(id).next:
				draw_line(at[id], at[next], _cfg.length_link_color, _cfg.length_link_width, true)
		for id: int in at:
			var node := _map.node(id)
			var side := _cfg.length_boss_node_size if node.kind == RunNode.Kind.BOSS else _cfg.length_node_size
			var color: Color = _cfg.length_kind_colors[mini(node.kind, _cfg.length_kind_colors.size() - 1)]
			Slant.fill(self, Rect2(at[id] - Vector2.ONE * side / 2.0, Vector2.ONE * side), color)
