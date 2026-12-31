class_name ChoiceBox
extends Control
## A short question over the screen with one button per answer. Back (Escape, gamepad B) closes it with -1.
## It opens as a leaning band across the screen; its buttons work from the first moment.
## Look: content/ui/ui_style.tres. It frees itself once answered.
## Given `cards` (one {"picture": Texture2D, "line": String, "note": String} for each answer) the answers are
## cards side by side along the bottom and the screen behind stays in sight.

signal answered(index: int)

var buttons: Array[Button] = []
var _previous: Control
var _sheet: PopSheet
var _side_by_side := false


static func ask(parent: Node, question: String, answers: PackedStringArray, focused := 0,
		cards: Array[Dictionary] = []) -> ChoiceBox:
	var box := ChoiceBox.new()
	box.name = "ChoiceBox"
	box._previous = parent.get_viewport().gui_get_focus_owner()
	if cards.is_empty():
		box._build(question, answers)
	else:
		box._build_cards(question, answers, cards)
	parent.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if cards.is_empty():
		UiNav.keep_focus(box.buttons)
	else:
		UiNav.keep_focus_row(box.buttons)
		box._slide_cards_up()  # only now are they in the tree
	if box._side_by_side:  # left and right go between the two answers, and up and down do as well
		for i in box.buttons.size():
			var other := box.buttons[i].get_path_to(box.buttons[1 - i])
			box.buttons[i].focus_neighbor_left = other
			box.buttons[i].focus_neighbor_right = other
	box.buttons[focused].grab_focus()
	AudioHub.play(box.get_tree(), &"ui_open")
	return box


## A visible way out for the mouse, for a question whose answers have none. Returns the box.
func with_back() -> ChoiceBox:
	var back := Button.new()
	back.name = "Back"
	back.text = "< Back"
	back.theme_type_variation = &"SlantButton"
	back.focus_mode = Control.FOCUS_NONE  # keys and gamepad have Escape and B
	back.position = Vector2(32, 32)  # tune-ok: layout
	back.pressed.connect(answer.bind(-1))
	add_child(back)
	return self


func answer(index: int) -> void:
	if is_queued_for_deletion():
		return
	if index < 0:
		AudioHub.play(get_tree(), &"ui_back")
	var screen := get_parent()
	screen.remove_child(self)
	if _sheet != null:
		_sheet.leave(screen)
	queue_free()
	if is_instance_valid(_previous) and _previous.is_inside_tree():  # an answer may move the focus on
		_previous.grab_focus()
	answered.emit(index)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_pause")):
		get_viewport().set_input_as_handled()
		answer(-1)


func _build_cards(question: String, answers: PackedStringArray, cards: Array[Dictionary]) -> void:
	var style := UiStyle.get_style()
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_bottom", int(style.card_bottom))
	margin.add_theme_constant_override("margin_top", int(style.card_bottom))
	add_child(margin)
	var rows := VBoxContainer.new()
	rows.alignment = BoxContainer.ALIGNMENT_END
	rows.add_theme_constant_override("separation", style.dialog_gap)
	margin.add_child(rows)
	var title := Label.new()
	title.text = question
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", style.dialog_title_size)
	title.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # at the top: the squad stands between it and the cards
	margin.add_child(title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", style.card_gap)
	rows.add_child(row)
	for i in answers.size():
		var card := ChoiceCard.new(answers[i], cards[i])
		card.pressed.connect(answer.bind(i))
		row.add_child(card)
		buttons.append(card)


func _slide_cards_up() -> void:
	var style := UiStyle.get_style()
	for i in buttons.size():
		UiFx.enter([buttons[i]], Vector2(0.0, style.card_in_slide), style.card_in_delay + i * style.card_in_step, 0.0,
				style.card_in_time)


func _build(question: String, answers: PackedStringArray) -> void:
	var style := UiStyle.get_style()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(style.dialog_padding))
	center.add_child(margin)
	_sheet = PopSheet.make(margin)
	add_child(_sheet)
	move_child(_sheet, 0)
	var highlight := UiHighlight.new()
	highlight.overhang = 0.0
	highlight.shift = 0.0
	margin.add_child(highlight)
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
	var config := Content.registry.options()
	var holder: BoxContainer = rows
	_side_by_side = answers.size() == 2 and config != null and config.question_lines.has(question)  # tune-ok
	if _side_by_side:
		title.add_theme_font_size_override("font_size", config.question_title_size)
		var line := Label.new()
		line.text = config.question_lines[question]
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_font_size_override("font_size", config.explain_size)
		rows.add_child(line)
		holder = HBoxContainer.new()
		holder.alignment = BoxContainer.ALIGNMENT_CENTER
		holder.add_theme_constant_override("separation", config.answer_gap)
		rows.add_child(holder)
	for i in answers.size():
		var button := Button.new()
		button.text = answers[i]
		button.theme_type_variation = &"MenuEntry"
		button.custom_minimum_size.y = style.dialog_button_height
		button.add_theme_font_size_override("font_size", style.dialog_button_size)
		button.pressed.connect(answer.bind(i))
		UiFx.focus_on_hover(button)  # one mark for mouse and keys
		if _side_by_side:
			button.custom_minimum_size.x = config.answer_width
		holder.add_child(button)
		buttons.append(button)
	highlight.track(buttons)
