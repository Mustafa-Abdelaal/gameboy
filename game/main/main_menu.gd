extends Control
## Main menu: Battle asks which battle (the golden one, or endless waves through team select), Run is
## the node-map run, Options opens the options screen, Quit asks and closes the game.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TEAM_SELECT_SCENE := "res://game/main/team_select.tscn"
const GALLERY_SCENE := "res://game/gallery/gallery.tscn"
const ANIMATION_GRID_SCENE := "res://game/animation_ui/animation_grid.tscn"
const OPTIONS_SCENE := preload("res://game/main/options.tscn")
const GOLDEN_PICTURE := preload("res://assets/ui/battle_golden.png")
const ENDLESS_PICTURE := preload("res://assets/ui/battle_endless.png")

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
var _squad: MenuSquad  # made in _show_leader(), so a menu that closes at once leaves nothing behind
var _leader: HeroView
@onready var _leader_name: HBoxContainer = %LeaderName  # element icons and name, bottom right
var _entries: Array[Button] = []
var _faded: Array[CanvasItem] = []  # what steps back while "Which battle?" is open
var _fade_tween: Tween
var _on_battle := 0.0  # seconds Battle has been highlighted
var _still := 0.0  # seconds since the last press
var _alive_left := 0.0  # seconds of the leader's clip still to play
var _next_alive := 0.0  # the _still at which it plays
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
	var problem := RunSession.load_problem()
	if not problem.is_empty():  # stands where Continue would
		var line := Label.new()
		line.name = "LoadProblem"
		line.text = problem
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = _run_button.custom_minimum_size.x
		line.add_theme_font_size_override("font_size", 20)  # tune-ok: look only
		_run_button.get_parent().add_child(line)
		_run_button.get_parent().move_child(line, _run_button.get_index())
	elif SaveStore.has_run():
		var cont := Button.new()
		cont.name = "ContinueButton"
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
	(%Developer as Control).visible = developer
	if developer:
		var rehearse := Button.new()
		rehearse.name = "RehearsalButton"
		rehearse.text = "Rehearsal"
		rehearse.custom_minimum_size = _animations_button.custom_minimum_size
		rehearse.theme_type_variation = &"MenuEntry"
		rehearse.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rehearse.pressed.connect(_on_rehearsal_pressed)
		_animations_button.add_sibling(rehearse)
	_options_button.pressed.connect(_on_options_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_start_button.grab_focus()
	var developer_row: Array[Button] = []
	for child in %Menu.get_children():
		if child is Button:
			_entries.append(child)
	for child in %Developer.get_children():
		if child is Button and developer:
			developer_row.append(child)
	var highlight: UiHighlight = %Highlight
	for entry in _entries + developer_row:
		entry.focus_entered.connect(_explain.bind(entry))
	for button in developer_row:
		button.add_theme_font_size_override("font_size", UiStyle.get_style().menu_developer_size)
	highlight.track(_entries + developer_row)
	(%Developer as Control).modulate.a = UiStyle.get_style().menu_developer_alpha
	_join_ends(_entries, developer_row)
	_place.claim(self, &"menu", MenuPlaceConfig.get_config().hero_place)
	(%GhostWord as GhostWord).alpha = UiStyle.get_style().menu_ghost_alpha
	_explain(_start_button)
	_show_leader()
	_next_alive = UiStyle.get_style().hero_alive_first
	_faded = [$Margin, highlight, %Developer, %Hints, _leader_name]
	_fade_in_once()
	var arriving: Array = [%Tag, %TitleTop, %TitleBottom, highlight]
	UiDrift.arrive(arriving + %Menu.get_children() + developer_row, [%Explain, _leader_name], [%Hints],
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


## Down on the last entry goes to the first and up on the first to the last. The developer buttons, when
## there are any, sit between those two ends as a row of their own.
func _join_ends(entries: Array[Button], developer_row: Array[Button]) -> void:
	var first: Button = entries.front()
	var last: Button = entries.back()
	if developer_row.is_empty():
		first.focus_neighbor_top = first.get_path_to(last)
		last.focus_neighbor_bottom = last.get_path_to(first)
		return
	UiNav.keep_focus_row(developer_row)
	for button in developer_row:
		button.focus_neighbor_top = button.get_path_to(last)
		button.focus_neighbor_bottom = button.get_path_to(first)
	first.focus_neighbor_top = first.get_path_to(developer_row.front())
	last.focus_neighbor_bottom = last.get_path_to(developer_row.front())


## Everything around the list answers the highlighted entry: the line that explains it, the big faint
## word, and the color and push of the backdrop.
func _explain(entry: Button) -> void:
	var text: Label = %ExplainText
	text.text = EXPLAIN.get(entry.text, "")
	var at := _entries.find(entry)
	if at < 0:  # a developer button: below the list
		at = _entries.size()
	if at == _marked:
		return
	var style := UiStyle.get_style()
	var side := 1.0 if at > _marked else -1.0
	_marked = at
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


## The saved squad's first hero stands in the place; with none saved, the first finished hero there is.
func _show_leader() -> void:
	var squad := PackedStringArray()  # the saved squad without any unfinished hero (no body or no moves)
	for id in SaveStore.load_squad():
		var saved := Content.registry.character(StringName(id))
		if saved != null and RosterGrid.is_finished(saved):
			squad.append(id)
	var leader := Content.registry.character(StringName(squad[0])) if not squad.is_empty() else null
	if leader == null:
		var all: Array[CharacterData] = []
		for id in Content.registry.ids_of(&"CharacterData"):
			all.append(Content.registry.character(id))
		for hero in RosterGrid.ordered(all):
			if RosterGrid.is_finished(hero):
				leader = hero
				break
	_squad = MenuSquad.new()
	add_child(_squad)
	_squad.setup(_place, squad)
	_squad.send_away()  # back from team select: only the leader stays
	if leader == null:
		return
	_leader = HeroView.new()
	_leader.name = "Leader"
	_leader.closeness = UiStyle.get_style().hero_closeness
	_leader.place = _place
	_leader.swaps = true  # the name is written by this screen
	_leader.place_index = MenuPlaceConfig.get_config().hero_place
	(%LeaderSlot as Control).add_child(_leader)
	_leader.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_leader.show_hero(leader)
	_write_name(leader)


func _write_name(hero: CharacterData) -> void:
	var style := UiStyle.get_style()
	for id in hero.elements:
		_leader_name.add_child(AttributeBadge.make(id, style.menu_element_side))
	var label := Label.new()
	label.name = "Name"
	label.text = hero.display_name
	label.theme_type_variation = &"TitleLabel"
	label.add_theme_font_size_override("font_size", style.menu_name_size)
	_leader_name.add_child(label)


func _process(delta: float) -> void:
	var style := UiStyle.get_style()
	_on_battle = _on_battle + delta if _start_button.has_focus() else 0.0
	if _on_battle >= style.squad_ready_wait and _squad != null:
		_squad.read()
	if get_node_or_null("ChoiceBox") != null:
		return
	_still += delta
	if _alive_left > 0.0:
		_alive_left -= delta
		if _alive_left <= 0.0:
			_rest_leader()
	elif _still >= _next_alive:
		_next_alive += style.hero_alive_every
		_play_alive()


## Any press starts the wait again.
func _input(event: InputEvent) -> void:
	if event.is_pressed():
		_still = 0.0
		_next_alive = UiStyle.get_style().hero_alive_first


## The leader's model, its skin and its player, when it stands there with a victory clip of its own; else empty.
func _leader_clips() -> Dictionary:
	if _leader == null or not _leader.has_model():
		return {}
	var model := _place.model_at(_leader.place_index)
	if model == null:
		return {}
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skin := _leader.shown_look().worn()
	var clip: StringName = skin.moments.get(&"victory", &"")
	if player == null or clip == &"" or not player.has_animation(clip):
		return {}
	return {"model": model, "skin": skin, "player": player, "clip": clip}


## The leader plays their victory clip once.
func _play_alive() -> void:
	var found := _leader_clips()
	if found.is_empty():
		return
	var blend := UiStyle.get_style().hero_alive_blend
	var player: AnimationPlayer = found["player"]
	var clip: StringName = found["clip"]
	_alive_left = maxf(player.get_animation(clip).length - blend, blend)
	player.play(clip, blend)


## Back to idle.
func _rest_leader() -> void:
	_alive_left = 0.0
	var found := _leader_clips()
	if found.is_empty():
		return
	var player: AnimationPlayer = found["player"]
	var idle: StringName = (found["skin"] as SkinData).anim_idle
	if player.has_animation(idle):
		player.play(idle, UiStyle.get_style().hero_alive_blend)
	else:
		PreviewStage.play_idle(found["model"], found["skin"])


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


## "Which battle?": the camera draws back, the squad arrives and the two battles stand as cards below them.
func _on_start_pressed() -> void:
	var box := ChoiceBox.ask(self, "Which battle?", ["Golden battle", "Endless waves"],
			0 if SaveStore.golden_chosen() else 1, _battle_cards()).with_back()
	box.answered.connect(_on_battle_chosen)
	if _alive_left > 0.0:
		_rest_leader()
	_squad.bring()
	_place.go_to(&"line_up", MenuPlaceConfig.get_config().hero_place, MenuPlaceConfig.get_config().go_time)
	_step_back(true)


func _battle_cards() -> Array[Dictionary]:
	var best := SaveStore.load_best()
	var note := "No best yet."
	if best["has_best"]:
		note = "Best: %d waves, %d enemies." % [best["waves_cleared"], best["enemies_defeated"]]
	return [{"picture": GOLDEN_PICTURE, "line": "Two waves, then the Flame Reaver."},
			{"picture": ENDLESS_PICTURE, "line": "Waves without end. How far do you get?", "note": note}]


## The lists and the word fade while the question is open.
func _step_back(away: bool) -> void:
	if _fade_tween != null:
		_fade_tween.kill()
	var style := UiStyle.get_style()
	_fade_tween = create_tween().set_parallel(true)
	for node in _faded:
		var shown := style.menu_developer_alpha if node == %Developer else 1.0
		_fade_tween.tween_property(node, "modulate:a", 0.0 if away else shown, style.menu_fade_time)
	(%GhostWord as GhostWord).visible = not away


## Both battles go to team select first: they are played with the squad picked there.
func _on_battle_chosen(index: int) -> void:
	if index < 0:
		_squad.leave()
		_place.go_to(&"menu", MenuPlaceConfig.get_config().hero_place, MenuPlaceConfig.get_config().back_time)
		_step_back(false)
		return
	var golden := index == 0
	SaveStore.save_golden_chosen(golden)
	RunSetup.choose_battle(golden)
	_fade_to.call(TEAM_SELECT_SCENE)


## A new run in two presses: Run, then "start now" (the last run length and squad). The other answer goes
## through the length and squad screens. A saved run is only thrown away by an answer that says so.
func _on_run_pressed() -> void:
	var saved := SaveStore.has_run()
	var last := StringName(RunSession.get_profile().last_length)  # kept across restarts
	if Content.registry.run_config().difficulty(last) != null:
		RunSession.pending_difficulty = last
	var difficulty := Content.registry.run_config().difficulty(RunSession.pending_difficulty)
	var now := "start now (%s)" % difficulty.display_name
	var answers: PackedStringArray = ["Cancel", "Abandon and " + now, "Abandon and choose"] if saved \
			else ["S" + now.substr(1), "Choose length and squad"]
	var box := ChoiceBox.ask(self, "Abandon the saved run?" if saved else "New run", answers).with_back()
	box.answered.connect(func(index: int) -> void:
		var choice := index - 1 if saved else index  # 0 = start now, 1 = choose
		if index < 0 or choice < 0:
			return
		# The old save stays: the new run's first save (at the hub) writes over it.
		if choice == 0:
			_quick_run()
		else:
			_fade_to.call(RunSession.DIFFICULTY_SCENE))


## The last squad if it still fits, else one drawn by chance.
func _quick_run() -> void:
	var config := Content.registry.run_config()
	var roster := Content.registry.meta().starting_roster
	var ids: Array = Array(RunSession.get_profile().last_squad).filter(func(id: String) -> bool:
		return roster.any(func(c: CharacterData) -> bool: return str(c.id) == id))
	if ids.size() != mini(config.starting_squad_size, roster.size()):
		ids = []
	RunSession.start(RunSession.pending_difficulty, ids)
	_fade_to.call(RunSession.MAP_SCENE)
	UiNav.forget(RunSession.MAP_SCENE)  # back from the hub lands on Continue, not on Run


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
