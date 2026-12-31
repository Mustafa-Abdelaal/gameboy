extends Control
## Animations entry: a grid of every character (the gallery's tiles). Picking one opens the
## assign screen for that character. Back returns to the main menu.

const MENU_SCENE := "res://game/main/main_menu.tscn"

## How Back leaves (tests replace it).
var _fade_to: Callable = func(path: String) -> void: UiNav.go(get_tree(), path)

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
			UiNav.go(get_tree(), AssignScreen.SCENE))
		_grid.add_child(tile)
	_back.pressed.connect(func() -> void: _fade_to.call(MENU_SCENE))
	_back.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_fade_to.call(MENU_SCENE)
