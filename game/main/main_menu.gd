extends Control
## Main menu: Start opens team select, Options opens the options screen, Quit closes the game.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TEAM_SELECT_SCENE := "res://game/main/team_select.tscn"
const GALLERY_SCENE := "res://game/gallery/gallery.tscn"
const ANIMATION_GRID_SCENE := "res://game/animation_ui/animation_grid.tscn"
const OPTIONS_SCENE := preload("res://game/main/options.tscn")

@onready var _start_button: Button = %StartButton
@onready var _run_button: Button = %RunButton
@onready var _gallery_button: Button = %GalleryButton
@onready var _animations_button: Button = %AnimationsButton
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
	elif WindowFit.is_custom() and s["window_width"] > 0 and s["window_height"] > 0:
		WindowFit.apply(s["window_width"])
	else:
		WindowFit.apply(WindowFit.FILL_REQUEST)  # default: biggest 16:9 that fits the screen


func _ready() -> void:
	UiTheme.apply(self)
	_apply_saved_settings()
	AudioHub.get_hub(get_tree())
	RunSession.clear()  # no node-map run goes on once you are in the menu
	_start_button.pressed.connect(_on_start_pressed)
	_run_button.pressed.connect(_on_run_pressed)
	if SaveStore.has_run():
		var cont := Button.new()
		cont.text = "Continue"
		cont.custom_minimum_size = _run_button.custom_minimum_size
		cont.add_theme_font_size_override("font_size", 32)  # tune-ok
		cont.pressed.connect(_on_continue_pressed)
		_run_button.get_parent().add_child(cont)
		_run_button.get_parent().move_child(cont, _run_button.get_index())
		cont.grab_focus.call_deferred()
	_gallery_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(GALLERY_SCENE))
	_animations_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(ANIMATION_GRID_SCENE))
	_options_button.pressed.connect(_on_options_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_start_button.grab_focus()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(TEAM_SELECT_SCENE)

func _on_run_pressed() -> void:
	if not SaveStore.has_run():
		get_tree().change_scene_to_file(RunSession.DIFFICULTY_SCENE)
		return
	var dialog := ConfirmationDialog.new()
	dialog.dialog_text = "Abandon the saved run?"
	dialog.ok_button_text = "Abandon"
	dialog.confirmed.connect(func() -> void:
		SaveStore.delete_run()
		get_tree().change_scene_to_file(RunSession.DIFFICULTY_SCENE))
	add_child(dialog)
	dialog.popup_centered()


func _on_continue_pressed() -> void:
	if RunSession.resume():
		get_tree().change_scene_to_file(RunSession.resume_scene())
	else:
		get_tree().change_scene_to_file(RunSession.MENU_SCENE)


func _on_options_pressed() -> void:
	var options := OPTIONS_SCENE.instantiate()
	options.closed.connect(_options_button.grab_focus)
	add_child(options)


func _on_quit_pressed() -> void:
	get_tree().quit()
