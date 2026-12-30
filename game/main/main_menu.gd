extends Control
## Main menu: Battle asks which battle (the golden one, or endless waves through team select), Run is
## the node-map run, Options opens the options screen, Quit asks and closes the game.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TEAM_SELECT_SCENE := "res://game/main/team_select.tscn"
const GALLERY_SCENE := "res://game/gallery/gallery.tscn"
const ANIMATION_GRID_SCENE := "res://game/animation_ui/animation_grid.tscn"
const OPTIONS_SCENE := preload("res://game/main/options.tscn")

## What the line under the list says about the highlighted entry, by the entry's text.
const EXPLAIN := {
	"Continue": "Pick up your saved run where you left it.",
	"Battle": "One fight with a squad you pick: the golden battle or endless waves.",
	"Run": "A map of fights and a shop, on the way to the boss.",
	"Collection": "Look at every hero, their moves, looks and weapons.",
	"Options": "Sound, window and controls.",
	"Quit": "Close the game.",
	"Animations": "Building tool: check and assign every hero's animations.",
	"Rehearsal": "Building tool: try any move in a practice room.",
}

@onready var _start_button: Button = %StartButton
@onready var _run_button: Button = %RunButton
@onready var _gallery_button: Button = %GalleryButton
@onready var _animations_button: Button = %AnimationsButton
@onready var _options_button: Button = %OptionsButton
@onready var _quit_button: Button = %QuitButton


static var _settings_applied := false
static var _faded_in := false

var _place: MenuPlace
var _marked := -1  # the place in the list of the entry last explained
var _explain_tween: Tween

## How the launch flags change scene (tests replace it).
var _change_scene: Callable = func(path: String) -> void: get_tree().change_scene_to_file.call_deferred(path)
## How Battle goes on to team select (tests replace it).
var _fade_to: Callable = func(path: String) -> void: UiNav.go(get_tree(), path)


func _apply_saved_settings() -> void:
	if _settings_applied:
		return
	_settings_applied = true
	WindowFit.apply_sharp_at_start(get_tree().root, OS.get_cmdline_user_args())
	var s := SaveStore.load_settings()
	if s["fullscreen"]:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif WindowFit.is_custom() and s["window_width"] > 0 and s["window_height"] > 0:
		WindowFit.apply(s["window_width"])
	else:
		WindowFit.apply(WindowFit.FILL_REQUEST)  # default: biggest 16:9 that fits the screen


func _ready() -> void:
	UiTheme.apply(self, false)  # no fade: the sheet of UiWipe uncovers the screen
	_place = UiTheme.swap_place(self)
	var emblem := MenuEmblem.new()
	add_child(emblem)
	move_child(emblem, 1)  # below the menu
	_apply_saved_settings()
	AudioHub.get_hub(get_tree())
	RunSession.clear()  # no node-map run goes on once you are in the menu
	RunSetup.rehearse_hero = &""  # leaving a rehearsal: the next battle is a normal one
	RunSetup.fixed_encounter = &""
	RunSetup.picked_squad = false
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
	var developer := AnimationMapStore.developer_mode()
	_animations_button.visible = developer
	(%DeveloperHeading as Label).visible = developer
	if developer:
		var rehearse := Button.new()
		rehearse.name = "RehearsalButton"
		rehearse.text = "Rehearsal"
		rehearse.custom_minimum_size = _run_button.custom_minimum_size
		rehearse.theme_type_variation = &"MenuEntry"
		rehearse.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rehearse.pressed.connect(_on_rehearsal_pressed)
		_animations_button.add_sibling(rehearse)
	_options_button.pressed.connect(_on_options_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_start_button.grab_focus()
	var entries: Array[Button] = []
	for child in %Menu.get_children():
		if child is Button:
			entries.append(child)
			(child as Button).focus_entered.connect(_explain.bind(child))
	var highlight: UiHighlight = %Highlight
	highlight.track(entries)
	_join_ends(entries)
	_place.claim(self, &"menu", MenuPlaceConfig.get_config().hero_place)
	_explain(_start_button)
	_show_leader(emblem)
	_fade_in_once()
	var arriving: Array = [%Tag, %TitleTop, %TitleBottom, highlight]
	UiDrift.arrive(arriving + %Menu.get_children(), [$Explain], [%Hints],
			Vector2(-UiStyle.get_style().enter_slide, 0.0))
	var style := UiStyle.get_style()  # once all is still, read the screens next door in the background
	get_tree().create_timer(style.drift_hint_delay + style.drift_enter_time).timeout.connect(
			UiNav.warm.bind(PackedStringArray([TEAM_SELECT_SCENE, GALLERY_SCENE])))


## The first picture of the game comes up from black, with the place and the leader already asked for.
func _fade_in_once() -> void:
	if _faded_in:
		return
	_faded_in = true
	var cover := CanvasLayer.new()
	cover.layer = 98  # tune-ok: above the screen, under the change of screen
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_child(black)
	add_child(cover)
	var tween := cover.create_tween()
	tween.tween_property(black, "color:a", 0.0, UiStyle.get_style().first_fade_time)
	tween.tween_callback(cover.queue_free)


## Down on the last entry goes to the first, and up on the first to the last.
func _join_ends(entries: Array[Button]) -> void:
	var shown := entries.filter(func(entry: Button) -> bool: return entry.visible)
	var first: Button = shown.front()
	var last: Button = shown.back()
	first.focus_neighbor_top = first.get_path_to(last)
	last.focus_neighbor_bottom = last.get_path_to(first)


## Everything around the list answers the highlighted entry: the line that explains it, the big faint
## word, and the color and push of the backdrop.
func _explain(entry: Button) -> void:
	var text: Label = %ExplainText
	text.text = EXPLAIN.get(entry.text, "")
	if entry.get_index() == _marked:
		return
	var style := UiStyle.get_style()
	var side := 1.0 if entry.get_index() > _marked else -1.0
	_marked = entry.get_index()
	(%GhostWord as GhostWord).show_word(entry.text, side)
	_place.set_tint(style.entry_tints.get(entry.text, style.backdrop_tint))
	if _explain_tween != null:
		_explain_tween.kill()
	text.offset_transform_enabled = true
	text.offset_transform_position = Vector2(style.explain_slide, 0.0)
	text.modulate.a = 0.0
	_explain_tween = text.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_explain_tween.tween_property(text, "offset_transform_position", Vector2.ZERO, style.ghost_in_time)
	_explain_tween.tween_property(text, "modulate:a", 1.0, style.ghost_in_time)


## The saved squad's first hero stands where the emblem is; with no saved squad the emblem stays.
func _show_leader(emblem: Control) -> void:
	var squad := SaveStore.load_squad()
	var leader := Content.registry.character(StringName(squad[0])) if not squad.is_empty() else null
	if leader == null:
		return
	emblem.hide()
	var view := HeroView.new()
	view.name = "Leader"
	view.closeness = UiStyle.get_style().hero_closeness
	view.place = _place
	view.name_right = true
	view.place_index = MenuPlaceConfig.get_config().hero_place
	(%LeaderSlot as Control).add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.show_hero(leader)


## `--rehearse=<hero>` goes straight into that hero's rehearsal, the first time only. An unknown
## name prints the valid ones and leaves you on the menu.
func _open_rehearsal(args: PackedStringArray) -> bool:
	var id := RunSetup.rehearse_arg(args)
	if id == &"" or RunSetup.rehearse_flag_used:
		return false
	RunSetup.rehearse_flag_used = true
	if Content.registry.character(id) == null:
		printerr(RunSetup.unknown_hero_message(id, Content.registry))
		return false
	RunSetup.rehearse_hero = id
	_change_scene.call(BATTLE_SCENE)
	return true


func _on_start_pressed() -> void:
	var box := ChoiceBox.ask(self, "Which battle?", ["Golden battle", "Endless waves"],
			0 if SaveStore.golden_chosen() else 1)
	box.answered.connect(_on_battle_chosen)


## Both battles go to team select first: they are played with the squad picked there.
func _on_battle_chosen(index: int) -> void:
	if index < 0:
		return
	var golden := index == 0
	SaveStore.save_golden_chosen(golden)
	RunSetup.choose_battle(golden)
	_fade_to.call(TEAM_SELECT_SCENE)


func _on_run_pressed() -> void:
	if not SaveStore.has_run():
		UiNav.go(get_tree(), RunSession.DIFFICULTY_SCENE)
		return
	var box := ChoiceBox.ask(self, "Abandon the saved run?", ["Cancel", "Abandon"])
	box.answered.connect(func(index: int) -> void:
		if index == 1:
			SaveStore.delete_run()
			UiNav.go(get_tree(), RunSession.DIFFICULTY_SCENE))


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
	var box := ChoiceBox.ask(self, "Quit the game?", ["Cancel", "Quit"])
	box.answered.connect(func(index: int) -> void:
		if index == 1:
			get_tree().quit())
