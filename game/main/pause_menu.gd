extends Control
## Pause overlay of the battle (the battle pauses the tree; this keeps running).
## Escape, gamepad B or Menu resume. Options and Controls open on top. Give up and Restart ask first. In a run's fight
## Give up's button leaves instead: the run is saved at the hub, so only this fight starts over. Once the fight is
## decided it is already booked (or the run is over), and the words say that instead. Outside a run, Give up
## on a decided fight or wave says what it still does.
## The buttons stand on a dark leaning sheet that comes in from the left, with the battle in sight beside it.

signal resume_requested
signal give_up_requested
signal restart_requested

const LEAVE_TEXT := "Leave (run is saved)"
const LEAVE_EXPLAIN := "To the menu. Continue brings the run back; this fight starts over."
const LEAVE_WON_EXPLAIN := "To the menu. Continue brings the run back; this fight is already won."
const LEAVE_OVER_TEXT := "Leave"
const LEAVE_OVER_EXPLAIN := "To the menu. This run is over."
const RESTART_QUESTION := "Restart this fight? Progress in it is lost."
## Outside a run, once the sim has decided (`decided`): the line under the list, Give up's question and
## Restart's question.
const DECIDED_WORDS := {
	&"won": ["This fight is already won. Giving up changes nothing.", "Give up? This fight is already won.",
			"This fight is already won. Restarting throws the win away."],
	&"lost": ["This fight is already lost. Giving up changes nothing.", "Give up? This fight is already lost.", RESTART_QUESTION],
	&"wave": ["This wave is won and counted. Giving up ends the battle here.", "Give up? This wave is already won.",
			"This wave is already won. Restarting goes back to wave 1."],
}

const OPTIONS_SCENE := preload("res://game/main/options.tscn")

## What the line under the list says about the highlighted entry, by its button's name.
const EXPLAIN := {
	&"ResumeButton": "Go on where you stopped.",
	&"PauseRestartButton": "Fight this battle again from its start.",
	&"PauseControlsButton": "Every key and gamepad button.",
	&"PauseOptionsButton": "Window, sound and comfort.",
	&"GiveUpButton": "End this battle now. It counts as lost.",
}

const GLYPHS := {
	&"ResumeButton": "play",
	&"PauseRestartButton": "again",
	&"PauseControlsButton": "pad",
	&"PauseOptionsButton": "gear",
	&"GiveUpButton": "flag",
}

@onready var _resume: Button = %ResumeButton
@onready var _options: Button = %PauseOptionsButton
@onready var _give_up: Button = %GiveUpButton
@onready var _restart: Button = %PauseRestartButton
@onready var _controls: Button = %PauseControlsButton
@onready var _center: Control = $Center
@onready var _rows: VBoxContainer = $Center/Panel/VBox

var decided := &""  # set by the battle as it opens this: a DECIDED_WORDS key, or empty while undecided

var _sheet: PopSheet
var _explain := Label.new()
var _was_open := false
var _squad := PauseSquad.new()
var _hid_hud := false  # step_back hid the battle's display, so step_forward brings it back
var _pieces: Array = []  # the parts of the display it hid (untyped: a floating number may be freed meanwhile)
var _alphas := {}  # piece -> its own alpha, while it fades
var _fade: Tween


func _ready() -> void:
	_build_look()
	_resume.pressed.connect(resume_requested.emit)
	_give_up.pressed.connect(_ask_give_up)
	_restart.pressed.connect(_ask_restart)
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
			_give_up.text = "Give up" if RunSession.state == null else _leave_words()[0]
			var shown: Array = [_resume, _restart, _controls, _options, _give_up].filter(
					func(button: Button) -> bool: return button.visible)
			UiNav.keep_focus(shown)
			_resume.grab_focus()
			UiFx.enter(shown, Vector2(-UiStyle.get_style().dialog_slide, 0.0)))


## The battle pauses: its display (`hud_up`, not already hidden by a move) fades away with `hide_hud`,
## and the squad and the wave come in beside the menu.
func step_back(hide_hud: Callable, hud_up: bool, heroes: Array, wave: String) -> void:
	_end_fade()
	_squad.show_squad(heroes, wave)
	_hid_hud = hud_up
	if not hud_up:
		return
	_pieces.clear()
	for child in get_parent().get_children():
		var piece := child as CanvasItem
		if piece != null and piece != self and piece.visible:
			_pieces.append(piece)
	hide_hud.call()
	_pieces = _pieces.filter(func(piece) -> bool: return is_instance_valid(piece) and not piece.visible)
	for piece in _pieces:
		piece.visible = true
	_fade_pieces(false, Content.registry.options().hud_out_time)


## The battle goes on: what step_back hid comes back with `show_hud`.
func step_forward(show_hud: Callable) -> void:
	_end_fade()
	if not _hid_hud:
		return
	_hid_hud = false
	show_hud.call()
	_fade_pieces(true, Content.registry.options().hud_in_time)


func _fade_pieces(coming: bool, time: float) -> void:
	_pieces = _pieces.filter(func(piece) -> bool: return is_instance_valid(piece))
	if _pieces.is_empty():
		return
	_fade = create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for piece in _pieces:
		_alphas[piece] = piece.modulate.a
		if coming:
			piece.modulate.a = 0.0
		_fade.tween_property(piece, "modulate:a", _alphas[piece] if coming else 0.0, time)
	_fade.chain().tween_callback(_end_fade)


## Puts a fade straight at its end: the pieces get their own alpha back, hidden ones stay hidden.
func _end_fade() -> void:
	if _fade != null:
		_fade.kill()
		_fade = null
	for piece in _alphas:
		if is_instance_valid(piece):
			piece.modulate.a = _alphas[piece]
			if _hid_hud:
				piece.visible = false
	_alphas.clear()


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
		entry.focus_entered.connect(func() -> void:
			_explain.text = EXPLAIN[entry.name]
			if entry == _give_up and RunSession.state != null:
				_explain.text = _leave_words()[1]
			elif entry == _give_up and decided != &"":
				_explain.text = DECIDED_WORDS[decided][0])
		MenuGlyph.dress(entry, GLYPHS[entry.name], Content.registry.options().icon_size)
		MenuGlyph.line_under(entry)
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
	_explain.add_theme_font_size_override("font_size", style.row_text_size)
	_explain.add_theme_color_override("font_color", style.text_main)
	_explain.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_squad)
	for line: Control in [_explain, hints]:
		line.custom_minimum_size.y = style.options_row_height
		_rows.add_child(line)


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_pause")):
		get_viewport().set_input_as_handled()
		AudioHub.play(get_tree(), &"ui_back")  # the Resume button makes this sound by itself
		resume_requested.emit()


func _ask_give_up() -> void:
	var question: String = "Give up this battle?" if decided == &"" else DECIDED_WORDS[decided][1]
	var box := ChoiceBox.ask(self, question, ["No", "Give up"]) if RunSession.state == null \
			else ChoiceBox.ask(self, _leave_words()[2], ["No", "Leave"])
	box.answered.connect(func(index: int) -> void:
		if index == 1:
			give_up_requested.emit()
		else:
			_give_up.grab_focus())


## Restart is only shown outside a run.
func _ask_restart() -> void:
	var question: String = RESTART_QUESTION if decided == &"" else DECIDED_WORDS[decided][2]
	ChoiceBox.ask(self, question, ["No", "Yes"]).answered.connect(func(index: int) -> void:
		if index == 1:
			restart_requested.emit()
		else:
			_restart.grab_focus())


## In a run's fight: the leave button, its line under the list and the question it asks.
func _leave_words() -> Array[String]:
	var state := RunSession.state
	if state.is_finished():
		return [LEAVE_OVER_TEXT, LEAVE_OVER_EXPLAIN, "Leave? This run is over."]
	if not state.is_open():
		return [LEAVE_TEXT, LEAVE_WON_EXPLAIN, "Leave? This fight is won and saved."]
	return [LEAVE_TEXT, LEAVE_EXPLAIN, "Leave? Your run is saved; this fight starts over."]


func _on_options() -> void:
	var options := OPTIONS_SCENE.instantiate()
	options.closed.connect(_options.grab_focus)
	add_child(options)
