class_name ChoiceBox
extends Control
## A short question over the screen with one button per answer. Back (Escape, gamepad B) closes it with -1.
## It opens as a leaning band across the screen; its buttons work from the first moment.
## Look: content/ui/ui_style.tres. It frees itself once answered.

signal answered(index: int)

var buttons: Array[Button] = []
var _previous: Control
var _opened := 0.0  # 0 to 1
var _dim := ColorRect.new()
var _band := Control.new()
var _content: Control


static func ask(parent: Node, question: String, answers: PackedStringArray, focused := 0) -> ChoiceBox:
	var box := ChoiceBox.new()
	box.name = "ChoiceBox"
	box._previous = parent.get_viewport().gui_get_focus_owner()
	box._build(question, answers)
	parent.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiNav.keep_focus(box.buttons)
	box.buttons[focused].grab_focus()
	AudioHub.play(box.get_tree(), &"ui_open")
	return box


func answer(index: int) -> void:
	if is_queued_for_deletion():
		return
	if index < 0:
		AudioHub.play(get_tree(), &"ui_back")
	get_parent().remove_child(self)
	queue_free()
	if is_instance_valid(_previous) and _previous.is_inside_tree():  # an answer may move the focus on
		_previous.grab_focus()
	answered.emit(index)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_pause")):
		get_viewport().set_input_as_handled()
		answer(-1)


func _process(delta: float) -> void:
	if _opened >= 1.0:
		return
	var style := UiStyle.get_style()
	_opened = minf(_opened + minf(delta, style.wipe_max_step) / style.dialog_open_time, 1.0)
	_show_opened()


func _show_opened() -> void:
	var eased := ease(_opened, UiStyle.get_style().dialog_open_curve)
	_dim.modulate.a = eased
	_content.modulate.a = eased
	_content.offset_transform_position.x = (1.0 - eased) * UiStyle.get_style().dialog_slide
	_band.queue_redraw()


## A dark band from side to side that opens from its middle, with a gold line along both edges.
func _draw_band() -> void:
	var style := UiStyle.get_style()
	var middle := _band.size.y / 2.0
	var half := (_content.size.y / 2.0 + style.dialog_band_tilt) * ease(_opened, style.dialog_open_curve)
	var wide := _band.size.x
	var tilt := style.dialog_band_tilt
	var top := [Vector2(0.0, middle - half + tilt), Vector2(wide, middle - half - tilt)]
	var bottom := [Vector2(wide, middle + half - tilt), Vector2(0.0, middle + half + tilt)]
	if half > tilt:
		_band.draw_colored_polygon(PackedVector2Array(top + bottom), style.dialog_band_color)
	for line: Array in [top, bottom]:
		_band.draw_line(line[0], line[1], style.accent, style.dialog_band_line, true)


func _build(question: String, answers: PackedStringArray) -> void:
	var style := UiStyle.get_style()
	_dim.color = style.dialog_dim
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_band.set_anchors_preset(Control.PRESET_FULL_RECT)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.draw.connect(_draw_band)
	add_child(_band)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(style.dialog_padding))
	center.add_child(margin)
	margin.offset_transform_enabled = true
	margin.offset_transform_visual_only = true
	_content = margin
	var rows := VBoxContainer.new()
	rows.custom_minimum_size.x = style.dialog_width
	rows.add_theme_constant_override("separation", style.dialog_gap)
	margin.add_child(rows)
	var title := Label.new()
	title.text = question
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", style.dialog_title_size)
	rows.add_child(title)
	for i in answers.size():
		var button := Button.new()
		button.text = answers[i]
		button.custom_minimum_size.y = style.dialog_button_height
		button.add_theme_font_size_override("font_size", style.dialog_button_size)
		button.pressed.connect(answer.bind(i))
		button.mouse_entered.connect(button.grab_focus)  # one mark for mouse and keys
		rows.add_child(button)
		buttons.append(button)
	_show_opened()
