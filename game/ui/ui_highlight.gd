class_name UiHighlight
extends Control
## One gold leaning bar for a whole list: it travels to the chosen entry instead of each entry lighting up
## by itself. The edge in front leads and the one behind catches up. Put it behind the list and call
## track(), or add_row() for a row that holds more than one thing. The chosen entry gets dark lettering
## and moves a little to the right. Look and times: UiStyle.

const COLOR_NAMES: Array[StringName] = [&"font_color", &"font_hover_color", &"font_focus_color",
		&"font_pressed_color", &"font_hover_pressed_color"]

var overhang := UiStyle.get_style().highlight_overhang  # how far the bar sticks out left of the entry
var reach := 0.0  # and right of it
var shift := UiStyle.get_style().highlight_shift  # how far the chosen entry moves right
var tail := true

var _chosen: Control  # the control with the focus
var _boxes := {}  # control that takes the focus -> the row the bar covers
var _words := {}  # the same control -> what gets dark lettering
var _before := {}  # what is dark now -> the colors it had of its own
var _from := Vector2.ZERO  # top and bottom edge when the travel began
var _edges := Vector2.ZERO  # top and bottom edge now
var _travel := 1.0
var _strength := 0.0  # 1 while the list has the focus, lower while a box or another screen has it
var _flash := 0.0
var _shifts := {}  # row -> how far it has moved right, 0 to 1
var _shine := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Follow the focus among `buttons`.
func track(buttons: Array[Button]) -> void:
	for button in buttons:
		add_row(button, button, [button])


## While `focus` has the focus the bar covers `row`, and `words` (labels, buttons) get dark lettering.
func add_row(focus: Control, row: Control, words: Array[Control]) -> void:
	_boxes[focus] = row
	_words[focus] = words
	_shifts[row] = 0.0
	row.offset_transform_enabled = true
	row.offset_transform_visual_only = true  # the mouse area stays where the list put it
	focus.focus_entered.connect(_choose.bind(focus))
	focus.focus_exited.connect(_color.bind(focus, false))
	if focus is BaseButton:
		(focus as BaseButton).pressed.connect(func() -> void: _flash = 1.0)
	if focus.has_focus():
		_choose(focus)


## The entry the bar is on (the control with the focus), or null.
func chosen() -> Control:
	return _chosen


func _choose(focus: Control) -> void:
	_color(focus, true)
	if focus == _chosen:
		return
	var first := _chosen == null
	_chosen = focus
	_from = _edges
	_travel = 1.0 if first else 0.0


func _color(focus: Control, on: bool) -> void:
	for word: Control in _words[focus]:
		if on == _before.has(word):
			continue
		if on:
			var own := {}
			for color_name in COLOR_NAMES:
				if word.has_theme_color_override(color_name):
					own[color_name] = word.get_theme_color(color_name)
				word.add_theme_color_override(color_name, UiStyle.get_style().highlight_text)
			_before[word] = own
		else:
			for color_name in COLOR_NAMES:
				word.remove_theme_color_override(color_name)
				if _before[word].has(color_name):
					word.add_theme_color_override(color_name, _before[word][color_name])
			_before.erase(word)


func _process(delta: float) -> void:
	if not is_instance_valid(_chosen) or not _chosen.is_inside_tree():
		return
	var style := UiStyle.get_style()
	_travel = minf(_travel + delta / style.highlight_time, 1.0)
	_flash = maxf(_flash - delta / style.highlight_flash_time, 0.0)
	var step := delta / style.highlight_time
	_strength = move_toward(_strength, 1.0 if _chosen.has_focus() else style.highlight_rest, step)
	_shine = fmod(_shine + delta / style.highlight_shine_every, 1.0)
	for row: Control in _shifts:
		_shifts[row] = move_toward(_shifts[row], 1.0 if row == _boxes[_chosen] and _chosen.has_focus() else 0.0, step)
		# as a share of the row's size: UiFx.enter moves the same row in pixels at the same time
		row.offset_transform_position_ratio.x = _shifts[row] * shift / maxf(row.size.x, 1.0)
	var box := _chosen_box()
	var goal := Vector2(box.position.y, box.end.y)
	var lead := ease(_travel, style.highlight_lead_curve)
	var lag := ease(_travel, style.highlight_lag_curve)
	var down := goal.x >= _from.x
	_edges = Vector2(lerpf(_from.x, goal.x, lag if down else lead), lerpf(_from.y, goal.y, lead if down else lag))
	queue_redraw()


func _chosen_box() -> Rect2:
	var box: Rect2 = _boxes[_chosen].get_global_rect()
	box.position -= global_position
	return box


func _draw() -> void:
	if not is_instance_valid(_chosen):
		return
	var style := UiStyle.get_style()
	var box := _chosen_box()
	var bar := Rect2(box.position.x - overhang, _edges.x, box.size.x + overhang + reach, _edges.y - _edges.x)
	var shadow := Rect2(bar.position + style.highlight_shadow_offset, bar.size)
	Slant.fill(self, shadow, Color(style.wipe_second_color, style.highlight_shadow_alpha * _strength))
	Slant.fill(self, bar, Color(style.accent.lerp(Color.WHITE, _flash), _strength))
	if tail:
		var end := Rect2(bar.end.x + style.highlight_tail_gap, bar.position.y, style.highlight_tail_width, bar.size.y)
		Slant.fill(self, end, Color(style.accent, _strength))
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
