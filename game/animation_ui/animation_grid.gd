extends Control
## Animations entry: a grid of every character (the gallery's tiles). Picking one opens the
## assign screen for that character. Back returns to the main menu.

const MENU_SCENE := "res://game/main/main_menu.tscn"

@onready var _grid: GridContainer = %Grid
@onready var _back: Button = %BackButton


func _ready() -> void:
	UiTheme.apply(self)
	UiTheme.swap_background(self)
	var heroes: Array[CharacterData] = []
	for res in Content.registry.all_of(&"CharacterData"):
		heroes.append(res as CharacterData)
	heroes = RosterGrid.offered(heroes)
	heroes.sort_custom(func(a: CharacterData, b: CharacterData) -> bool: return a.id < b.id)
	for hero in heroes:
		var tile := Gallery.make_tile(hero)
		tile.toggle_mode = false
		tile.pressed.connect(func() -> void:
			AssignScreen.pending_character = hero.id
			get_tree().change_scene_to_file(AssignScreen.SCENE))
		_grid.add_child(tile)
	_back.pressed.connect(func() -> void: UiNav.go(get_tree(), MENU_SCENE))
	_back.grab_focus.call_deferred()
