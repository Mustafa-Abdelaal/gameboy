extends Node3D
## Empty battle stage. The combat system will be built on top of this later.

const MENU_SCENE := "res://game/main/main_menu.tscn"

@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_back_button.pressed.connect(_on_back_pressed)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)
