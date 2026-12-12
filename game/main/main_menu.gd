extends Control
## Main menu: Start opens team select, Options opens the options screen, Quit closes the game.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TEAM_SELECT_SCENE := "res://game/main/team_select.tscn"
const OPTIONS_SCENE := preload("res://game/main/options.tscn")

@onready var _start_button: Button = %StartButton
@onready var _options_button: Button = %OptionsButton
@onready var _quit_button: Button = %QuitButton


static var _settings_applied := false


func _apply_saved_settings() -> void:
	if _settings_applied:
		return
	_settings_applied = true
	var s := SaveStore.load_settings()
	if s["fullscreen"]:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif s["window_width"] > 0 and s["window_height"] > 0:
		DisplayServer.window_set_size(Vector2i(s["window_width"], s["window_height"]))


func _ready() -> void:
	_apply_saved_settings()
	AudioHub.get_hub(get_tree())
	_start_button.pressed.connect(_on_start_pressed)
	_options_button.pressed.connect(_on_options_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_start_button.grab_focus()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(TEAM_SELECT_SCENE)

func _on_options_pressed() -> void:
	var options := OPTIONS_SCENE.instantiate()
	options.closed.connect(_options_button.grab_focus)
	add_child(options)


func _on_quit_pressed() -> void:
	get_tree().quit()
