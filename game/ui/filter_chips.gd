class_name FilterChips
extends HBoxContainer
## The roster filter on team select: All, then every element, then every class that a hero has. One
## chip is on at a time; pressing it again goes back to All. Nothing shows when no hero has the data.

## The chosen element or class id; &"" = all.
signal picked(id: StringName)
## The highlight moved to a chip, by keys, gamepad or mouse hover.
signal named(id: StringName)

var active: StringName = &""
var _config := TeamSelectConfig.get_config()
var _chips: Array[Chip] = []


func setup(heroes: Array[CharacterData]) -> void:
	add_theme_constant_override("separation", _config.chip_gap)
	var elements := Attributes.ELEMENTS.filter(func(id: StringName) -> bool:
		return heroes.any(func(h: CharacterData) -> bool: return h.elements.has(id)))
	var classes := Attributes.CLASSES.filter(func(id: StringName) -> bool:
		return heroes.any(func(h: CharacterData) -> bool: return h.combat_class == id))
	visible = not (elements.is_empty() and classes.is_empty())
	if not visible:
		return
	_add(&"")
	for group: Array in [elements, classes]:
		if group.is_empty():
			continue
		var space := Control.new()
		space.custom_minimum_size.x = _config.chip_gap
		add_child(space)
		for id: StringName in group:
			_add(id)


func chips() -> Array[Chip]:
	return _chips


func chip(id: StringName) -> Chip:
	for found in _chips:
		if found.id == id:
			return found
	return null


func pick(id: StringName) -> void:
	active = &"" if id == active else id
	for found in _chips:
		found.queue_redraw()
	picked.emit(active)


## Left and right run along the row; the ends go to `left` and `right`.
func link(left: Control, right: Control) -> void:
	for i in _chips.size():
		var found := _chips[i]
		found.focus_neighbor_left = (_chips[i - 1] if i > 0 else left).get_path()
		found.focus_neighbor_right = (_chips[i + 1] if i + 1 < _chips.size() else right).get_path()
		found.focus_neighbor_top = found.get_path()


func _add(id: StringName) -> void:
	var made := Chip.new(self, id)
	add_child(made)
	_chips.append(made)
	made.pressed.connect(pick.bind(id))
	made.focus_entered.connect(func() -> void: named.emit(id))


class Chip extends Button:
	var id: StringName
	var _row: FilterChips
	var _config := TeamSelectConfig.get_config()

	func _init(row: FilterChips, of: StringName) -> void:
		_row = row
		id = of
		name = "All" if of == &"" else String(of)
		custom_minimum_size = _config.chip_size
		for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		if of != &"":
			tooltip_text = AttributeIcons.get_icons().name_of(of)
		mouse_entered.connect(grab_focus)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	## On = a gold frame and a gold bar under it; highlighted = a gold frame that stands out further.
	func _draw() -> void:
		var style := UiStyle.get_style()
		var on := _row.active == id
		var rect := Rect2(Vector2.ZERO, size)
		var box := _config.panel_box(style.accent if on else _config.panel_border,
				_config.picked_border_width if on else _config.panel_border_width)
		draw_style_box(box, rect)
		if id == &"":
			var font := _config.font
			var size_px := _config.caption_font_size
			var baseline := (size.y + font.get_ascent(size_px) - font.get_descent(size_px)) / 2.0  # tune-ok
			draw_string(font, Vector2(0, baseline), "All", HORIZONTAL_ALIGNMENT_CENTER, size.x, size_px, style.text_main)
		else:
			var side := Vector2.ONE * _config.chip_icon_side
			AttributeBadge.paint(self, Rect2((size - side) / 2.0, side), id)  # tune-ok
		if on:
			draw_rect(Rect2(0, size.y + _config.focus_gap, size.x, _config.focus_border_width), style.accent)
		if has_focus():
			var ring := _config.panel_box(style.accent, _config.focus_border_width)
			ring.draw_center = false
			draw_style_box(ring, rect.grow(_config.focus_gap))
