extends GdUnitTestSuite
## "Start now" names the run length used last time, also after the game is opened again.

const MENU := "res://game/main/main_menu.tscn"
const SQUAD := "res://game/run_ui/run_squad_pick.tscn"
const SAVE := "user://test_last_run_length_tmp.cfg"


func before_test() -> void:
	SaveStore.path_override = SAVE
	_restart()


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.delete_profile()
	_restart()
	SaveStore.path_override = ""


## What a fresh start of the game remembers in memory: nothing.
func _restart() -> void:
	RunSession.clear()
	RunSession.profile = null
	RunSession.pending_difficulty = &"short"


func _open(path: String) -> Node:
	var screen: Node = load(path).instantiate()
	add_child(screen)
	auto_free(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	return screen


func test_start_now_names_the_last_length_after_a_reload() -> void:
	var profile := MetaProfile.new()
	var size := Content.registry.run_config().starting_squad_size
	for character in RosterGrid.offered(Content.registry.meta().starting_roster).slice(0, size):
		profile.last_squad.append(str(character.id))
	RunSession.profile = profile
	RunSession.pending_difficulty = &"normal"
	var squad: Node = await _open(SQUAD)
	squad._enter = func() -> void: pass
	squad._begin()
	remove_child(squad)
	SaveStore.delete_run()
	_restart()
	var menu: Node = await _open(MENU)
	menu._on_run_pressed()
	await get_tree().process_frame
	var box := menu.get_node("ChoiceBox") as ChoiceBox
	var normal := Content.registry.run_config().difficulty(&"normal").display_name
	assert_str(box.buttons[0].text).is_equal("Start now (%s)" % normal)
