class_name KeyHints
extends Label
## A line of key hints that follows the device last used: keyboard and mouse, or gamepad.

@export var keyboard_text: String
@export var gamepad_text: String

const STICK_DEADZONE := 0.5  # not gameplay: a resting stick must not switch the text


func _ready() -> void:
	text = keyboard_text if Input.get_connected_joypads().is_empty() else gamepad_text


## Other hints from now on (another tab), for the device in use.
func show_texts(keyboard: String, gamepad: String) -> void:
	var on_pad := text == gamepad_text
	keyboard_text = keyboard
	gamepad_text = gamepad
	text = gamepad if on_pad else keyboard


func _input(event: InputEvent) -> void:
	var motion := event as InputEventJoypadMotion
	if event is InputEventJoypadButton or (motion != null and absf(motion.axis_value) > STICK_DEADZONE):
		text = gamepad_text
	elif event is InputEventKey or event is InputEventMouseButton:
		text = keyboard_text
