extends GdUnitTestSuite
## Smoke test: the project boots and the main menu has the buttons we expect.

const MENU_SCENE := "res://game/main/main_menu.tscn"
const BATTLE_SCENE := "res://game/battle/battle_placeholder.tscn"


func test_project_has_working_title() -> void:
	assert_str(ProjectSettings.get_setting("application/config/name")).is_not_empty()


func test_main_menu_has_start_and_quit_buttons() -> void:
	var menu: Control = auto_free(load(MENU_SCENE).instantiate())
	add_child(menu)
	assert_object(menu.get_node("%StartButton")).is_instanceof(Button)
	assert_object(menu.get_node("%QuitButton")).is_instanceof(Button)


func test_main_menu_start_button_points_at_battle_scene() -> void:
	var script: GDScript = load("res://game/main/main_menu.gd")
	var battle_path: String = script.get_script_constant_map()["BATTLE_SCENE"]
	assert_str(battle_path).is_equal(BATTLE_SCENE)
	assert_bool(ResourceLoader.exists(battle_path)).is_true()
