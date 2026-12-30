class_name PopSheet
extends Control
## What a pop-up stands on. The screen behind goes dark and a dark leaning shape opens with the content on
## it: a BAND from side to side, or a SIDE sheet that comes in from the left. It only draws, so whatever
## stands on it works from the first moment. After the pop-up is gone, leave() lets the shape snap shut
## over the screen, out of the way of keys and clicks. Look and times: UiStyle.

enum Shape { BAND, SIDE }

var _shape := Shape.BAND
var _content: Control  # moves and fades in with the sheet
var _opened := 0.0  # 0 to 1
var _leaving := false
var _tall := 0.0  # the content's height
var _blur := ColorRect.new()


func _init() -> void:
	var style := UiStyle.get_style()
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/ui/screen_blur.gdshader")
	for pair: Array in [["level", style.blur_level], ["spread", style.blur_spread], ["tint", style.bg_top],
			["mix_share", style.blur_mix], ["amount", 0.0]]:
		material.set_shader_parameter(pair[0], pair[1])
	_blur.material = material
	_blur.show_behind_parent = true  # the shape and its lines are drawn over it
	_blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_blur)


## A sheet under `content`, which must be a child of a container or stand still itself.
static func make(content: Control, shape := Shape.BAND) -> PopSheet:
	var sheet := PopSheet.new()
	sheet._shape = shape
	sheet._content = content
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_transform_enabled = true
	content.offset_transform_visual_only = true
	sheet._show_opened()
	return sheet


## Opens from the start again, for a pop-up that is only hidden in between.
func open() -> void:
	_opened = 0.0
	_show_opened()


## Leaves a copy on `screen`, just above its child number `at` (-1: on top), that shuts and frees itself.
func leave(screen: Node, at := -1) -> void:
	if screen == null or not screen.is_inside_tree():
		return
	var rest := PopSheet.new()
	rest.name = "ClosingSheet"
	rest._shape = _shape
	rest._leaving = true
	rest._opened = _opened
	rest._tall = _content.size.y if is_instance_valid(_content) else _tall
	rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rest.process_mode = Node.PROCESS_MODE_ALWAYS
	screen.add_child(rest)
	if at >= 0:
		screen.move_child(rest, at + 1)
	rest.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	var style := UiStyle.get_style()
	var step := minf(delta, style.wipe_max_step)
	if _leaving:
		_opened -= step / style.dialog_close_time
		if _opened <= 0.0:
			queue_free()
		queue_redraw()
	elif _opened < 1.0:
		_opened = minf(_opened + step / style.dialog_open_time, 1.0)
		_show_opened()


## Opening and shutting both start fast.
func _eased() -> float:
	var curve := UiStyle.get_style().dialog_open_curve
	return ease(maxf(_opened, 0.0), 1.0 / curve if _leaving else curve)


func _show_opened() -> void:
	var eased := _eased()
	_content.modulate.a = eased
	_content.offset_transform_position.x = (1.0 - eased) * (UiStyle.get_style().dialog_slide if _shape == Shape.BAND
			else -_side_width())
	queue_redraw()


## How far the side sheet has to come, its lean included.
func _side_width() -> float:
	var style := UiStyle.get_style()
	return style.dialog_side_width + style.slant * size.y / 2.0


func _draw() -> void:
	var style := UiStyle.get_style()
	var eased := _eased()
	(_blur.material as ShaderMaterial).set_shader_parameter(&"amount", clampf(eased, 0.0, 1.0))
	if _shape == Shape.BAND:
		_draw_band(style, eased)
	else:
		_draw_side(style, eased)


## It opens from its middle, with a gold line along both edges.
func _draw_band(style: UiStyle, eased: float) -> void:
	if not _leaving:
		_tall = _content.size.y
	var middle := size.y / 2.0
	var tilt := style.dialog_band_tilt
	var half := (_tall / 2.0 + tilt) * eased
	var top := [Vector2(0.0, middle - half + tilt), Vector2(size.x, middle - half - tilt)]
	var bottom := [Vector2(size.x, middle + half - tilt), Vector2(0.0, middle + half + tilt)]
	if half > tilt:
		draw_colored_polygon(PackedVector2Array(top + bottom), style.dialog_band_color)
	for line: Array in [top, bottom]:
		draw_line(line[0], line[1], style.accent, style.dialog_band_line, true)


## A leaning sheet over the left of the screen, with a gold line along its right edge.
func _draw_side(style: UiStyle, eased: float) -> void:
	var wide := _side_width()
	var box := Rect2(-(1.0 - eased) * wide - wide, 0.0, wide + style.dialog_side_width, size.y)
	Slant.fill(self, box, style.dialog_side_color)
	Slant.fill(self, Rect2(box.end.x + style.highlight_tail_gap, 0.0, style.strip_edge_width, size.y), style.accent)
