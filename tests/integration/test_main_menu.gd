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


func test_no_saved_squad_means_no_leader() -> void:
	assert_object(_leader(_open())).is_null()


func test_the_saved_squad_leader_is_shown() -> void:
	SaveStore.save_squad(PackedStringArray(["welt"]))
	var view := _leader(_open())
	assert_object(view).is_not_null()
	assert_str(str(view.hero().id)).is_equal("welt")
