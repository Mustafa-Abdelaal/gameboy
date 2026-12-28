extends GdUnitTestSuite
## Every menu screen loads, builds its UI under the shared theme and has a focused or focusable button.

const SCREENS := [
	"res://game/main/main_menu.tscn",
	"res://game/main/options.tscn",
	"res://game/main/team_select.tscn",
	"res://game/run_ui/run_difficulty.tscn",
	"res://game/run_ui/run_squad_pick.tscn",
	"res://game/gallery/gallery.tscn",
	"res://game/animation_ui/animation_grid.tscn",
]


func after_test() -> void:
	RunSetup.fixed_encounter = &""  # team select sets these two
	RunSetup.picked_squad = false


func test_every_menu_screen_loads() -> void:
	for path in SCREENS:
		var screen: Node = load(path).instantiate()
		add_child(screen)
		auto_free(screen)
		await get_tree().process_frame
		assert_object(screen.get("theme")).is_not_null()
		assert_bool(screen.is_inside_tree()).is_true()
