class_name UiHighlight
extends Control
## One gold leaning bar for a whole list: it travels to the chosen entry instead of each entry lighting up
## by itself. The edge in front leads and the one behind catches up. Put it behind the list and call
## track(). The chosen entry gets dark lettering and moves a little to the right. Look and times: UiStyle.

const COLOR_NAMES: Array[StringName] = [&"font_color", &"font_hover_color", &"font_focus_color",
		&"font_pressed_color", &"font_hover_pressed_color"]

var _buttons: Array[Button] = []
var _chosen: Button
var _from := Vector2.ZERO  # top and bottom edge when the travel began
var _edges := Vector2.ZERO  # top and bottom edge now
var _travel := 1.0
var _strength := 0.0  # 1 while the list has the focus, lower while a box or another screen has it
var _flash := 0.0
var _shifts := {}  # button -> how far it has moved right, 0 to 1
var _shine := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Follow the focus among `buttons`.
func track(buttons: Array[Button]) -> void:
	_buttons = buttons
	for button in buttons:
		_shifts[button] = 0.0
		button.offset_transform_enabled = true
		button.offset_transform_visual_only = true  # the mouse area stays where the list put it
		button.focus_entered.connect(_choose.bind(button))
		button.focus_exited.connect(_color.bind(button, false))
		button.pressed.connect(func() -> void: _flash = 1.0)
		if button.has_focus():
			_choose(button)


## The entry the bar is on, or null.
func chosen() -> Button:
	return _chosen


func _choose(button: Button) -> void:
	_color(button, true)
	if button == _chosen:
		return
	var first := _chosen == null
	_chosen = button
	_from = _edges
	_travel = 1.0 if first else 0.0


func _color(button: Button, on: bool) -> void:
	for color_name in COLOR_NAMES:
		if on:
			button.add_theme_color_override(color_name, UiStyle.get_style().highlight_text)
		else:
			button.remove_theme_color_override(color_name)


func _process(delta: float) -> void:
	if not is_instance_valid(_chosen) or not _chosen.is_inside_tree():
		return
	var style := UiStyle.get_style()
	_travel = minf(_travel + delta / style.highlight_time, 1.0)
	_flash = maxf(_flash - delta / style.highlight_flash_time, 0.0)
	var step := delta / style.highlight_time
	_strength = move_toward(_strength, 1.0 if _chosen.has_focus() else style.highlight_rest, step)
	_shine = fmod(_shine + delta / style.highlight_shine_every, 1.0)
	for button: Button in _shifts:
		_shifts[button] = move_toward(_shifts[button], 1.0 if button == _chosen and button.has_focus() else 0.0, step)
		# as a share of the button's size: UiFx.enter moves the same button in pixels at the same time
		button.offset_transform_position_ratio.x = _shifts[button] * style.highlight_shift / maxf(button.size.x, 1.0)
	var box := _chosen_box()
	var goal := Vector2(box.position.y, box.end.y)
	var lead := ease(_travel, style.highlight_lead_curve)
	var lag := ease(_travel, style.highlight_lag_curve)
	var down := goal.x >= _from.x
	_edges = Vector2(lerpf(_from.x, goal.x, lag if down else lead), lerpf(_from.y, goal.y, lead if down else lag))
	queue_redraw()


func _chosen_box() -> Rect2:
	var box := _chosen.get_global_rect()
	box.position -= global_position
	return box


func _draw() -> void:
	if not is_instance_valid(_chosen):
		return
	var style := UiStyle.get_style()
	var box := _chosen_box()
	var bar := Rect2(box.position.x - style.highlight_overhang, _edges.x,
			box.size.x + style.highlight_overhang, _edges.y - _edges.x)
	var shadow := Rect2(bar.position + style.highlight_shadow_offset, bar.size)
	Slant.fill(self, shadow, Color(style.wipe_second_color, style.highlight_shadow_alpha * _strength))
	Slant.fill(self, bar, Color(style.accent.lerp(Color.WHITE, _flash), _strength))
	var tail := Rect2(bar.end.x + style.highlight_tail_gap, bar.position.y, style.highlight_tail_width, bar.size.y)
	Slant.fill(self, tail, Color(style.accent, _strength))
	var room := bar.size.x - style.highlight_shine_width
	var at := _shine * style.highlight_shine_rest  # the light crosses in a part of the time and then rests
	if at < 1.0:
		var light := Color(1.0, 1.0, 1.0, style.highlight_shine_alpha * _strength * sin(at * PI))
		Slant.fill(self, Rect2(bar.position.x + room * at, bar.position.y, style.highlight_shine_width, bar.size.y), light)
	if _flash > 0.0:  # pressed: a thin frame jumps outward
		var grown := bar.grow(style.highlight_flash_grow * (1.0 - _flash))
		var corners := Slant.points(grown)
		corners.append(corners[0])
		draw_polyline(corners, Color(style.accent, _flash), 3.0, true)  # tune-ok: look only
