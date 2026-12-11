extends Control
## Main menu: Start opens the battle placeholder, Quit closes the game.

const BATTLE_SCENE := "res://game/battle/battle_placeholder.tscn"

@onready var _start_button: Button = %StartButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_start_button.pressed.connect(_on_start_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_start_button.grab_focus()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
