class_name FilterChips
extends HBoxContainer
## The roster filter on team select and in the Collection: one "Filter" button. It opens a small sheet under
## it with two rows, Element and Class (only those a hero has). One chip is on at a time; pressing it again
## goes back to everyone, and so does the icon with the x that stands beside the button while a filter is on.
## Back or a click beside the sheet closes it. Nothing shows when no hero has the data.

## The chosen element or class id; &"" = all.
signal picked(id: StringName)
## The highlight moved to the button or a chip, by keys, gamepad or mouse hover.
signal named(id: StringName)
## The sheet opened or closed.
signal toggled_sheet(open: bool)

## Presses that still reach the screen while the sheet is open: moving and choosing.
const SHEET_ACTIONS: Array[StringName] = [&"ui_left", &"ui_right", &"ui_up", &"ui_down", &"ui_accept"]
const WASD_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D]

var active: StringName = &""
var _config := TeamSelectConfig.get_config()
var _chips: Array[Chip] = []
var _rows: Array[Array] = []  # the sheet's chips, one array a row
var _button: Tag
var _clear: Tag
var _sheet: Control
var _panel: PanelContainer
var _named_label: Label
var _left: Control  # the button's neighbours, from link()
var _right: Control


func setup(heroes: Array[CharacterData]) -> void:
	add_theme_constant_override("separation", _config.chip_gap)
	var elements := Attributes.ELEMENTS.filter(func(id: StringName) -> bool:
		return heroes.any(func(h: CharacterData) -> bool: return h.elements.has(id)))
	var classes := Attributes.CLASSES.filter(func(id: StringName) -> bool:
		return heroes.any(func(h: CharacterData) -> bool: return h.combat_class == id))
	visible = not (elements.is_empty() and classes.is_empty())
	if not visible:
		return
	_clear = Tag.new(self, true)
	_button = Tag.new(self, false)
	for tag: Tag in [_clear, _button]:
		add_child(tag)
		tag.focus_entered.connect(func() -> void: named.emit(active))
	_clear.visible = false
	_clear.pressed.connect(_clear_filter)
	_button.pressed.connect(open)
	_build_sheet(elements, classes)


## The "Filter" button: what the screen's focus links point at. Null when nothing shows.
func button() -> Button:
	return _button


## The icon with the x beside the button; shown only while a filter is on.
func clear_button() -> Button:
	return _clear


func chips() -> Array[Chip]:
	return _chips


func chip(id: StringName) -> Chip:
	for found in _chips:
		if found.id == id:
			return found
	return null


func is_open() -> bool:
	return _sheet != null and _sheet.visible


func toggle() -> void:
	if is_open():
		close()
	else:
		open()


func open() -> void:
	# Not while the screen has it away (a hero's page, the line-up). The screens guard their T key themselves.
	if _sheet == null or is_open() or not is_visible_in_tree():
		return
	_sheet.visible = true
	_sheet.position = Vector2.ZERO
	_sheet.size = get_viewport_rect().size
	_panel.reset_size()
	var at := _button.get_global_rect()
	_panel.position = Vector2(clampf(at.end.x - _panel.size.x, 0.0, maxf(_sheet.size.x - _panel.size.x, 0.0)),
			at.end.y + _config.filter_sheet_drop)
	toggled_sheet.emit(true)
	(chip(active) if active != &"" else _chips[0]).grab_focus()


func close() -> void:
	if not is_open():
		return
	_sheet.visible = false
	_button.grab_focus()
	toggled_sheet.emit(false)


func pick(id: StringName) -> void:
	active = &"" if id == active else id
	var had_focus := _clear.has_focus()
	_clear.visible = active != &""
	if had_focus and not _clear.visible:
		_button.grab_focus()
	_button.queue_redraw()
	_clear.queue_redraw()
	for found in _chips:
		found.queue_redraw()
	_wire()
	picked.emit(active)
	close()


## Left of the button is the x (while a filter is on), then `left`; right of it is `right`.
func link(left: Control, right: Control) -> void:
	_left = left
	_right = right
	_wire()


## Down from the button and the x.
func link_below(below: Control) -> void:
	for tag: Tag in [_button, _clear]:
		if tag != null:
			tag.focus_neighbor_bottom = below.get_path()


func _wire() -> void:
	if _button == null or _left == null:
		return
	_button.focus_neighbor_left = (_clear if _clear.visible else _left).get_path()
	_button.focus_neighbor_right = _right.get_path()
	_button.focus_neighbor_top = _button.get_path()
	_clear.focus_neighbor_left = _left.get_path()
	_clear.focus_neighbor_right = _button.get_path()
	_clear.focus_neighbor_top = _clear.get_path()


func _clear_filter() -> void:
	pick(active)


func _input(event: InputEvent) -> void:
	if not is_open() or not (event is InputEventKey or event is InputEventJoypadButton):
		return
	if not event.is_pressed():
		return
	var key := event as InputEventKey
	if event.is_action_pressed(&"ui_cancel") or (key != null and key.physical_keycode == KEY_T):
		close()
	elif SHEET_ACTIONS.any(func(action: StringName) -> bool: return event.is_action(action)) \
			or (key != null and WASD_KEYS.has(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)):
		return
	get_viewport().set_input_as_handled()


## The sheet lies over the whole screen, so a click beside its panel closes it and reaches nothing else.
func _build_sheet(elements: Array, classes: Array) -> void:
	var style := UiStyle.get_style()
	_sheet = Control.new()
	_sheet.name = "FilterSheet"
	_sheet.top_level = true
	_sheet.z_index = 1
	_sheet.visible = false
	_sheet.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed:
			close())
	add_child(_sheet)
	_panel = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(_config.panel_color, 1.0)
	box.border_color = _config.panel_border
	box.set_border_width_all(_config.info_edge_width)
	box.set_content_margin_all(_config.padding)
	_panel.add_theme_stylebox_override("panel", box)
	_sheet.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", _config.padding)
	_panel.add_child(column)
	for group: Array in [["Element", elements], ["Class", classes]]:
		if (group[1] as Array).is_empty():
			continue
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", _config.chip_gap)
		column.add_child(line)
		var caption := _words(group[0], style.text_dim)
		caption.custom_minimum_size.x = _config.filter_caption_width
		line.add_child(caption)
		var row: Array[Chip] = []
		for id: StringName in group[1]:
			var made := Chip.new(self, id)
			line.add_child(made)
			_chips.append(made)
			row.append(made)
			made.pressed.connect(pick.bind(id))
			made.focus_entered.connect(_on_chip_focus.bind(id))
		_rows.append(row)
	_named_label = _words("", style.text_main)
	column.add_child(_named_label)
	_link_sheet.call_deferred()


func _words(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", _config.font)
	label.add_theme_font_size_override("font_size", _config.caption_font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _on_chip_focus(id: StringName) -> void:
	_named_label.text = AttributeIcons.get_icons().name_of(id)
	named.emit(id)


## The highlight stays inside the sheet.
func _link_sheet() -> void:
	if not is_inside_tree():
		return
	for r in _rows.size():
		var row: Array = _rows[r]
		for i in row.size():
			var found: Chip = row[i]
			var above: Array = _rows[maxi(r - 1, 0)]
			var below: Array = _rows[mini(r + 1, _rows.size() - 1)]
			found.focus_neighbor_left = (row[maxi(i - 1, 0)] as Chip).get_path()
			found.focus_neighbor_right = (row[mini(i + 1, row.size() - 1)] as Chip).get_path()
			found.focus_neighbor_top = (found if r == 0 else above[mini(i, above.size() - 1)] as Chip).get_path()
			found.focus_neighbor_bottom = (found if r == _rows.size() - 1 else below[mini(i, below.size() - 1)] as Chip).get_path()


class Chip extends Button:
	var id: StringName
	var _row: FilterChips
	var _config := TeamSelectConfig.get_config()

	func _init(row: FilterChips, of: StringName) -> void:
		_row = row
		id = of
		name = String(of)
		custom_minimum_size = _config.chip_size
		for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		tooltip_text = AttributeIcons.get_icons().name_of(of)
		UiFx.focus_on_hover(self)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	## On = a lit box with a gold bar under it; highlighted = the gold frame every highlight has.
	func _draw() -> void:
		var style := UiStyle.get_style()
		var on := _row.active == id
		var rect := Rect2(Vector2.ZERO, size)
		Slant.fill(self, rect, _config.panel_color.lerp(style.text_main, _config.chip_on_light) if on else style.strip_color)
		Slant.frame(self, rect, style.text_main if on else _config.panel_border, _config.panel_border_width)
		var side := Vector2.ONE * _config.chip_icon_side
		AttributeBadge.paint(self, Rect2((size - side) / 2.0, side), id)  # tune-ok
		if on:
			var low := style.slant * size.y / 2.0
			draw_rect(Rect2(-low, size.y + _config.focus_gap, size.x, _config.focus_border_width), style.accent)
		if has_focus():
			Slant.frame(self, rect.grow(_config.focus_gap), style.accent, _config.focus_border_width)


## The "Filter" button, or (`clearing`) the chosen filter's icon with an x. A gold bar says a filter is on.
class Tag extends Button:
	var _row: FilterChips
	var _clearing := false
	var _config := TeamSelectConfig.get_config()

	func _init(row: FilterChips, clearing: bool) -> void:
		_row = row
		_clearing = clearing
		name = "ClearFilter" if clearing else "FilterButton"
		custom_minimum_size = _config.filter_tag_size if clearing else _config.filter_button_size
		for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		UiFx.focus_on_hover(self)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		var style := UiStyle.get_style()
		var on := _row.active != &""
		var rect := Rect2(Vector2.ZERO, size)
		Slant.fill(self, rect, _config.panel_color.lerp(style.text_main, _config.chip_on_light) if on else style.strip_color)
		Slant.frame(self, rect, style.text_main if on else _config.panel_border, _config.panel_border_width)
		var font := _config.font
		var size_px := _config.caption_font_size
		var baseline := (size.y + font.get_ascent(size_px) - font.get_descent(size_px)) / 2.0  # tune-ok
		if not _clearing:
			draw_string(font, Vector2(0, baseline), "Filter", HORIZONTAL_ALIGNMENT_CENTER, size.x, size_px, style.text_main)
		elif on:
			var side := Vector2.ONE * _config.filter_tag_icon_side
			AttributeBadge.paint(self, Rect2(Vector2(_config.padding, (size.y - side.y) / 2.0), side), _row.active)  # tune-ok
			draw_string(font, Vector2(_config.padding + side.x, baseline), "x", HORIZONTAL_ALIGNMENT_CENTER,
					size.x - side.x - _config.padding * 2.0, size_px, style.text_main)
		if on:
			var low := style.slant * size.y / 2.0
			draw_rect(Rect2(-low, size.y + _config.focus_gap, size.x, _config.focus_border_width), style.accent)
		if has_focus():
			Slant.frame(self, rect.grow(_config.focus_gap), style.accent, _config.focus_border_width)
