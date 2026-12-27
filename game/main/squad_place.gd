class_name SquadPlace
extends Control
## One place on team select (front 1 to 4, back row or support): empty, or the portrait of the hero in
## it. It only draws and reports presses; the screen decides what a press does.

signal pressed
signal right_clicked

var hero: CharacterData
## "1" to "4", "B" or "S".
var mark := ""
## What an empty small place says ("Back row", "Support"); a front place shows its mark.
var empty_text := ""
## The next hero goes here: the gold edge pulses.
var is_target := false:
	set(value):
		is_target = value
		set_process(value)
		queue_redraw()

var _config := TeamSelectConfig.get_config()
var _icon: CharacterIcon
var _over := Control.new()  # drawn above the portrait
var _time := 0.0


## `wide` places show the name beside the portrait, small ones only the portrait.
func setup(place_mark: String, wide: bool, text_when_empty := "") -> void:
	mark = place_mark
	empty_text = text_when_empty
	custom_minimum_size = _config.place_size if wide else Vector2.ONE * _config.small_place_side
	size_flags_vertical = Control.SIZE_SHRINK_END
	focus_mode = Control.FOCUS_ALL
	set_process(false)
	_icon = CharacterIcon.make(null, _config.place_portrait if wide else _config.small_place_portrait)
	_icon.size = _icon.custom_minimum_size
	_icon.position = Vector2.ONE * (custom_minimum_size.y - _icon.size.y) / 2.0  # tune-ok
	_icon.visible = false
	add_child(_icon)
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_front)
	add_child(_over)
	focus_entered.connect(_show_focus.bind(true))
	focus_exited.connect(_show_focus.bind(false))
	mouse_entered.connect(grab_focus)


func set_hero(who: CharacterData) -> void:
	hero = who
	_icon.set_hero(who)
	_icon.visible = who != null
	_redraw()


## A new hero arrives: a small grow from the centre.
func pop() -> void:
	if not is_inside_tree():
		return
	pivot_offset = size / 2.0  # tune-ok
	scale = Vector2.ONE * _config.place_pop_scale
	create_tween().tween_property(self, "scale", Vector2.ONE * _resting_scale(), _config.place_pop_time)


## The look may have changed: draw the portrait again.
func refresh_look() -> void:
	_icon.queue_redraw()


func _resting_scale() -> float:
	return UiStyle.get_style().hover_scale if has_focus() else 1.0


func _redraw() -> void:
	queue_redraw()
	_over.queue_redraw()


func _show_focus(_on: bool) -> void:
	if is_inside_tree():
		pivot_offset = size / 2.0  # tune-ok
		create_tween().tween_property(self, "scale", Vector2.ONE * _resting_scale(), UiStyle.get_style().hover_time)
	_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		grab_focus()
		pressed.emit()
	elif click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		right_clicked.emit()
	elif event.is_action_pressed(&"ui_accept"):
		accept_event()
		pressed.emit()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_style_box(_config.panel_box(_config.panel_border, _config.panel_border_width), rect)
	if is_target:
		var gold := UiStyle.get_style().accent
		var wave := 0.5 + 0.5 * cos(_time * TAU / _config.target_pulse_time)  # tune-ok
		gold.a = lerpf(_config.target_pulse_low, 1.0, wave)
		var edge := _config.panel_box(gold, _config.picked_border_width)
		edge.draw_center = false
		draw_style_box(edge, rect)


func _paint_elements(from: Vector2) -> void:
	var side := Vector2.ONE * _config.element_side
	for i in hero.elements.size():
		AttributeBadge.paint(_over, Rect2(from + Vector2(i * side.x, 0), side), hero.elements[i])


func _draw_front() -> void:
	var style := UiStyle.get_style()
	var font := _config.font
	var small_text := _config.caption_font_size
	var rect := Rect2(Vector2.ZERO, size)
	var wide := custom_minimum_size.x > custom_minimum_size.y
	if hero == null:
		var text := mark if wide else empty_text
		var size_px := _config.place_mark_font_size if wide else small_text
		var y := (size.y + font.get_ascent(size_px) - font.get_descent(size_px)) / 2.0  # tune-ok
		_over.draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, size_px, style.text_dim)
	else:
		var frame := _config.panel_box(style.accent, _config.panel_border_width)
		frame.draw_center = false
		_over.draw_style_box(frame, rect)
		var badge := Rect2(size.x - _config.badge_side, 0, _config.badge_side, _config.badge_side)
		_over.draw_rect(badge, style.accent)
		var y := badge.position.y + (badge.size.y + font.get_ascent(small_text) - font.get_descent(small_text)) / 2.0  # tune-ok
		_over.draw_string(font, Vector2(badge.position.x, y), mark, HORIZONTAL_ALIGNMENT_CENTER, badge.size.x,
				small_text, style.bg_top)
		if wide:
			var left := _icon.position.x * 2.0 + _icon.size.x  # tune-ok
			var name_y := size.y / 2.0  # tune-ok
			_over.draw_string(font, Vector2(left, name_y), RosterGrid.short_name(hero), HORIZONTAL_ALIGNMENT_LEFT,
					size.x - left - _icon.position.x, _config.body_font_size, style.text_main)
		_paint_elements(Vector2(_icon.position.x * 2.0 + _icon.size.x, size.y / 2.0 + _config.row_gap) if wide  # tune-ok
				else Vector2(0, size.y - _config.element_side))
	if has_focus():
		var out := rect.grow(_config.focus_gap)
		var length := _config.focus_corner_length
		for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE]:
			var at := out.position + out.size * corner
			var inward := Vector2.ONE - corner * 2.0  # tune-ok
			_over.draw_polyline(PackedVector2Array([at + Vector2(inward.x * length, 0), at,
					at + Vector2(0, inward.y * length)]), style.accent, _config.focus_border_width)
