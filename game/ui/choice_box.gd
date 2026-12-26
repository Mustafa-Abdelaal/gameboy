class_name ChoiceBox
extends Control
## A short question over the screen with one button per answer. Back (Escape, gamepad B) closes it with -1.
## Look: content/ui/ui_style.tres. It frees itself once answered.

signal answered(index: int)

var buttons: Array[Button] = []
var _previous: Control


static func ask(parent: Node, question: String, answers: PackedStringArray, focused := 0) -> ChoiceBox:
	var box := ChoiceBox.new()
	box.name = "ChoiceBox"
	box._previous = parent.get_viewport().gui_get_focus_owner()
	box._build(question, answers)
	parent.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiNav.keep_focus(box.buttons)
	box.buttons[focused].grab_focus()
	return box


func answer(index: int) -> void:
	if is_queued_for_deletion():
		return
	get_parent().remove_child(self)
	queue_free()
	if is_instance_valid(_previous) and _previous.is_inside_tree():  # an answer may move the focus on
		_previous.grab_focus()
	answered.emit(index)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_pause")):
		get_viewport().set_input_as_handled()
		answer(-1)


func _build(question: String, answers: PackedStringArray) -> void:
	var style := UiStyle.get_style()
	var dim := ColorRect.new()
	dim.color = style.dialog_dim
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(style.dialog_padding))
	panel.add_child(margin)
	var rows := VBoxContainer.new()
	rows.custom_minimum_size.x = style.dialog_width
	rows.add_theme_constant_override("separation", style.dialog_gap)
	margin.add_child(rows)
	var title := Label.new()
	title.text = question
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
