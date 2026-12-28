extends Control
## Pause overlay of the battle (the battle pauses the tree; this keeps running).
## Escape, gamepad B or Menu resume. Options and Controls open on top. Give up asks first.
## The buttons stand on a dark leaning sheet that comes in from the left, with the battle in sight beside it.

signal resume_requested
signal give_up_requested
signal restart_requested

const OPTIONS_SCENE := preload("res://game/main/options.tscn")

## What the line under the list says about the highlighted entry, by its button's name.
const EXPLAIN := {
	&"ResumeButton": "Go on where you stopped.",
	&"PauseRestartButton": "Fight this battle again from its start.",
	&"PauseControlsButton": "Every key and gamepad button.",
	&"PauseOptionsButton": "Window, sound and comfort.",
	&"GiveUpButton": "End this battle now. It counts as lost.",
}

@onready var _resume: Button = %ResumeButton
@onready var _options: Button = %PauseOptionsButton
@onready var _give_up: Button = %GiveUpButton
@onready var _restart: Button = %PauseRestartButton
@onready var _controls: Button = %PauseControlsButton
@onready var _center: Control = $Center
@onready var _rows: VBoxContainer = $Center/Panel/VBox

var _sheet: PopSheet
var _explain := Label.new()
var _was_open := false


func _ready() -> void:
	_build_look()
	_resume.pressed.connect(resume_requested.emit)
	_give_up.pressed.connect(_ask_give_up)
	_restart.pressed.connect(restart_requested.emit)
	_controls.pressed.connect(func() -> void: ControlsTable.open_panel(self, _controls))
	_options.pressed.connect(_on_options)
	visibility_changed.connect(func() -> void:
		if _was_open and not visible and is_inside_tree():
			_sheet.leave.call_deferred(get_parent(), get_index())
		_was_open = visible
		if visible:
			AudioHub.play(get_tree(), &"ui_open")
			_sheet.open()
			_restart.visible = RunSession.state == null  # a node-map fight is not played twice
			var shown: Array = [_resume, _restart, _controls, _options, _give_up].filter(
					func(button: Button) -> bool: return button.visible)
			UiNav.keep_focus(shown)
			_resume.grab_focus()
			UiFx.enter(shown, Vector2(-UiStyle.get_style().dialog_slide, 0.0)))


## The scene holds a centred box; this makes it the sheet from the left. The nodes and what they do stay.
func _build_look() -> void:
	var style := UiStyle.get_style()
	var entries: Array[Button] = [_resume, _restart, _controls, _options, _give_up]
	for entry in entries:
		entry.theme_type_variation = &"MenuEntry"
		entry.remove_theme_font_size_override("font_size")
		entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for box: String in ["normal", "hover", "pressed", "focus"]:
			entry.add_theme_stylebox_override(box, StyleBoxEmpty.new())  # no margin: in line with the title
		entry.custom_minimum_size.y = style.pause_row_height
		entry.focus_entered.connect(func() -> void: _explain.text = EXPLAIN[entry.name])
	UiTheme.apply(self, false)
	($Dim as ColorRect).color = Color.TRANSPARENT  # the sheet darkens the battle; this still stops clicks
	_center.anchor_right = 0.0
	_center.offset_right = style.dialog_side_width
	_sheet = PopSheet.make(_center, PopSheet.Shape.SIDE)
	add_child(_sheet)
	move_child(_sheet, _center.get_index())
	var panel: PanelContainer = $Center/Panel
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var highlight := UiHighlight.new()
	panel.add_child(highlight)
	panel.move_child(highlight, 0)
	highlight.track(entries)
	_rows.add_theme_constant_override("separation", int(style.highlight_tail_gap))
	var title: Label = _rows.get_node("Title")
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", style.pause_title_size)
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var hints := KeyHints.new()
	hints.keyboard_text = "Space  choose      Esc  resume"
	hints.gamepad_text = "A  choose      B  resume"
	for line: Label in [_explain, hints]:
		line.add_theme_font_size_override("font_size", style.row_text_size)
		line.add_theme_color_override("font_color", style.text_main if line == _explain else style.text_dim)
		line.custom_minimum_size.y = style.options_row_height
		line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_rows.add_child(line)


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_pause")):
		get_viewport().set_input_as_handled()
		AudioHub.play(get_tree(), &"ui_back")  # the Resume button makes this sound by itself
		resume_requested.emit()


func _ask_give_up() -> void:
	var box := ChoiceBox.ask(self, "Give up this battle?", ["No", "Give up"])
	box.answered.connect(func(index: int) -> void:
		if index == 1:
			give_up_requested.emit()
		else:
			_give_up.grab_focus())


func _on_options() -> void:
	var options := OPTIONS_SCENE.instantiate()
	options.closed.connect(_options.grab_focus)
	add_child(options)
