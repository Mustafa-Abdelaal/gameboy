extends GdUnitTestSuite
## Choosing a new run over a saved one keeps the old save until the new run makes its own first save.

const MENU := "res://game/main/main_menu.tscn"
const SAVE := "user://test_new_run_keeps_save_tmp.cfg"
const OLD := {"old": true}


func before_test() -> void:
	SaveStore.path_override = SAVE
	RunSession.clear()
	RunSession.profile = MetaProfile.new()


func after_test() -> void:
	SaveStore.delete_run()
	SaveStore.delete_profile()
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.profile = null
	RunSession.pending_difficulty = &"short"
	RunSession.clear()


## Opens the menu over a saved run, presses New run and gives `answer` (1 = start now, 2 = choose).
func _abandon(answer: int) -> void:
	SaveStore.save_run(OLD)
	var menu: Node = load(MENU).instantiate()
	add_child(menu)
	auto_free(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	menu._fade_to = func(_path: String) -> void: pass
	menu._on_run_pressed()
	await get_tree().process_frame
	(menu.get_node("ChoiceBox") as ChoiceBox).answer(answer)
	await get_tree().process_frame


func test_backing_out_of_the_new_run_screens_keeps_the_old_run() -> void:
	await _abandon(2)
	assert_dict(SaveStore.load_run()).is_equal(OLD)


func test_the_new_runs_first_save_replaces_the_old_one() -> void:
	await _abandon(1)
	assert_object(RunSession.state).is_not_null()
	assert_dict(SaveStore.load_run()).is_equal(OLD)
	RunSession.save()  # what the hub does as it opens
	assert_bool(SaveStore.load_run().has("seed")).is_true()
