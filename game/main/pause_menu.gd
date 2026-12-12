extends Control
## Pause overlay of the battle (the battle pauses the tree; this keeps running).
## Escape resumes. Options opens the shared options screen on top.

signal resume_requested
signal give_up_requested

const OPTIONS_SCENE := preload("res://game/main/options.tscn")

@onready var _resume: Button = %ResumeButton
@onready var _options: Button = %PauseOptionsButton
@onready var _give_up: Button = %GiveUpButton


func _ready() -> void:
	UiTheme.apply(self, false)
	_resume.pressed.connect(resume_requested.emit)
	_give_up.pressed.connect(give_up_requested.emit)
	_options.pressed.connect(_on_options)
	visibility_changed.connect(func() -> void:
		if visible:
			UiFx.fade_in(self)
			_resume.grab_focus())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume_requested.emit()


func _on_options() -> void:
	var options := OPTIONS_SCENE.instantiate()
	options.closed.connect(_options.grab_focus)
	add_child(options)
