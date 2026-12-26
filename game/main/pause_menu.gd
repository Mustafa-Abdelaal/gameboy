extends Control
## Pause overlay of the battle (the battle pauses the tree; this keeps running).
## Escape, gamepad B or Menu resume. Options and Controls open on top. Give up asks first.

signal resume_requested
signal give_up_requested
signal restart_requested

const OPTIONS_SCENE := preload("res://game/main/options.tscn")

@onready var _resume: Button = %ResumeButton
@onready var _options: Button = %PauseOptionsButton
@onready var _give_up: Button = %GiveUpButton
@onready var _restart: Button = %PauseRestartButton
@onready var _controls: Button = %PauseControlsButton


func _ready() -> void:
	UiTheme.apply(self, false)
	_resume.pressed.connect(resume_requested.emit)
	_give_up.pressed.connect(_ask_give_up)
	_restart.pressed.connect(restart_requested.emit)
	_controls.pressed.connect(func() -> void: ControlsTable.open_panel(self, _controls))
	_options.pressed.connect(_on_options)
	visibility_changed.connect(func() -> void:
		if visible:
			UiFx.fade_in(self)
			_restart.visible = RunSession.state == null  # a node-map fight is not played twice
			var shown: Array = [_resume, _restart, _controls, _options, _give_up].filter(
					func(button: Button) -> bool: return button.visible)
			UiNav.keep_focus(shown)
			_resume.grab_focus())


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_pause")):
		get_viewport().set_input_as_handled()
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
