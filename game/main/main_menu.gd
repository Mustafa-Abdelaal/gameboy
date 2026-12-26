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

## How the launch flags change scene (tests replace it).
var _change_scene: Callable = func(path: String) -> void: get_tree().change_scene_to_file.call_deferred(path)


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
	UiTheme.swap_background(self)
	var emblem := MenuEmblem.new()
	add_child(emblem)
	move_child(emblem, 1)  # just above the backdrop, below the menu
	_apply_saved_settings()
	AudioHub.get_hub(get_tree())
	RunSession.clear()  # no node-map run goes on once you are in the menu
	RunSetup.rehearse_hero = &""  # leaving a rehearsal: the next battle is a normal one
	RunSetup.fixed_encounter = &""
	if _open_rehearsal(OS.get_cmdline_user_args()):
		return
	if "--golden" in OS.get_cmdline_user_args() and not RunSetup.golden_flag_used:
		RunSetup.golden_flag_used = true  # only the first time: the battle's menu button comes back here
		RunSetup.fixed_encounter = &"golden"
		get_tree().change_scene_to_file.call_deferred(BATTLE_SCENE)
		return
	_start_button.pressed.connect(_on_start_pressed)
	_run_button.pressed.connect(_on_run_pressed)
	if SaveStore.has_run():
		var cont := Button.new()
		cont.text = "Continue"
		cont.custom_minimum_size = _run_button.custom_minimum_size
		cont.theme_type_variation = &"MenuEntry"
		cont.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cont.pressed.connect(_on_continue_pressed)
		_run_button.get_parent().add_child(cont)
		_run_button.get_parent().move_child(cont, _run_button.get_index())
		cont.grab_focus.call_deferred()
	_gallery_button.pressed.connect(func() -> void: UiNav.go(get_tree(), GALLERY_SCENE))
	_animations_button.pressed.connect(func() -> void: UiNav.go(get_tree(), ANIMATION_GRID_SCENE))
	if AnimationMapStore.developer_mode():
		var rehearse := Button.new()
		rehearse.name = "RehearsalButton"
		rehearse.text = "Rehearsal"
		rehearse.custom_minimum_size = _run_button.custom_minimum_size
		rehearse.theme_type_variation = &"MenuEntry"
		rehearse.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rehearse.pressed.connect(_on_rehearsal_pressed)
		_options_button.get_parent().add_child(rehearse)
		_options_button.get_parent().move_child(rehearse, _options_button.get_index())
	_options_button.pressed.connect(_on_options_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_start_button.grab_focus()
	var menu: Control = %Menu
	UiFx.stagger(menu, 0.15)  # tune-ok: look only
	for title: Control in [%Tag, %TitleTop, %TitleBottom]:
		UiFx.pop_in(title)


## `--rehearse=<hero>` goes straight into that hero's rehearsal, the first time only. An unknown
## name prints the valid ones and leaves you on the menu.
func _open_rehearsal(args: PackedStringArray) -> bool:
	var id := RunSetup.rehearse_arg(args)
	if id == &"" or RunSetup.rehearse_flag_used:
		return false
	RunSetup.rehearse_flag_used = true
	if Content.registry.character(id) == null:
		printerr(RunSetup.unknown_hero_message(id))
		return false
	RunSetup.rehearse_hero = id
	_change_scene.call(BATTLE_SCENE)
	return true


func _on_start_pressed() -> void:
	UiNav.go(get_tree(), TEAM_SELECT_SCENE)

func _on_run_pressed() -> void:
	if not SaveStore.has_run():
		UiNav.go(get_tree(), RunSession.DIFFICULTY_SCENE)
		return
	var dialog := ConfirmationDialog.new()
	dialog.dialog_text = "Abandon the saved run?"
	dialog.ok_button_text = "Abandon"
	dialog.confirmed.connect(func() -> void:
		SaveStore.delete_run()
		UiNav.go(get_tree(), RunSession.DIFFICULTY_SCENE))
	add_child(dialog)
	dialog.popup_centered()


## Developer mode: the practice room, with Welt if the game has him, else the first hero.
func _on_rehearsal_pressed() -> void:
	var registry := Content.registry
	var hero := registry.character(&"welt")
	if hero == null:
		var ids := registry.ids_of(&"CharacterData")
		ids.sort()
		if ids.is_empty():
			return
		hero = registry.character(ids[0])
	RunSetup.rehearse_hero = hero.id
	UiNav.go(get_tree(), BATTLE_SCENE)


func _on_continue_pressed() -> void:
	if RunSession.resume():
		UiNav.go(get_tree(), RunSession.resume_scene())
	else:
		UiNav.go(get_tree(), RunSession.MENU_SCENE)


func _on_options_pressed() -> void:
	var options := OPTIONS_SCENE.instantiate()
	options.closed.connect(_options_button.grab_focus)
	add_child(options)


func _on_quit_pressed() -> void:
	get_tree().quit()
