extends GdUnitTestSuite
## Main menu: the box beside the list follows the highlight, and the saved squad's leader stands on the right.

const SCENE := "res://game/main/main_menu.tscn"
const SAVE := "user://test_main_menu_tmp.cfg"


func before_test() -> void:
	SaveStore.path_override = SAVE
	DirAccess.remove_absolute(SAVE)


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""


func _open() -> Control:
	var menu: Control = load(SCENE).instantiate()
	add_child(menu)
	auto_free(menu)
	return menu


func _leader(menu: Control) -> HeroView:
	return menu.get_node("%LeaderSlot").get_node_or_null("Leader") as HeroView


func test_the_box_explains_the_highlighted_entry() -> void:
	var menu := _open()
	var text: Label = menu.get_node("%ExplainText")
	assert_str(text.text).is_equal(menu.EXPLAIN["Battle"])
	(menu.get_node("%OptionsButton") as Button).grab_focus()
	assert_str(text.text).is_equal(menu.EXPLAIN["Options"])


func test_no_saved_squad_shows_the_first_finished_hero() -> void:
	var view := _leader(_open())
	assert_object(view).is_not_null()
	assert_bool(RosterGrid.is_finished(view.hero())).is_true()


func test_which_battle_brings_the_squad_and_back_sends_it_away() -> void:
	SaveStore.save_squad(PackedStringArray(["archer", "saber", "welt", "mash"]))
	var menu := _open()
	var place := MenuPlace.get_place(get_tree())
	(menu.get_node("%StartButton") as Button).pressed.emit()
	var box: ChoiceBox = menu.get_node("ChoiceBox")
	assert_int(box.buttons.size()).is_equal(2)
	assert_object(box.buttons[0]).is_instanceof(ChoiceCard)
	assert_object(box.buttons[0].find_valid_focus_neighbor(SIDE_RIGHT)).is_same(box.buttons[1])
	for i in 600:
		if place.standing(0) == &"saber" and place.standing(3) == &"mash":
			break
		await get_tree().process_frame
	assert_str(str(place.standing(1))).is_equal("archer")
	assert_str(str(place.standing(0))).is_equal("saber")
	assert_str(str(place.standing(2))).is_equal("welt")
	assert_str(str(place.standing(3))).is_equal("mash")
	box.answer(-1)
	for at: int in [0, 2, 3]:
		assert_str(str(place.standing(at))).is_empty()
	assert_str(str(place.standing(1))).is_equal("archer")


func test_the_saved_squad_leader_is_shown() -> void:
	SaveStore.save_squad(PackedStringArray(["welt"]))
	var view := _leader(_open())
	assert_object(view).is_not_null()
	assert_str(str(view.hero().id)).is_equal("welt")


func test_the_leader_plays_their_victory_clip_and_rests_again() -> void:
	for id: String in ["mash", "archer"]:
		SaveStore.save_squad(PackedStringArray([id]))
		var menu := _open()
		for i in 600:
			if not (menu._leader_clips() as Dictionary).is_empty():
				break
			await get_tree().process_frame
		var found: Dictionary = menu._leader_clips()
		assert_bool(found.is_empty()).override_failure_message(id + " has no clip to play").is_false()
		var player: AnimationPlayer = found["player"]
		var clip: StringName = found["clip"]
		print(id, " victory clip ", clip, " ", player.get_animation(clip).length, " s")
		menu._play_alive()
		assert_str(str(player.current_animation)).is_equal(str(clip))
		menu._rest_leader()
		assert_str(str(player.current_animation)).is_not_equal(str(clip))
		remove_child(menu)
