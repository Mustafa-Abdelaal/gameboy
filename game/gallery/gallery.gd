class_name Gallery
extends Control
## Gallery: a grid of every character's icon. Clicking one shows a slowly turning 3D
## preview of its model and the same stats-and-moves panel the team select uses.

const MENU_SCENE := "res://game/main/main_menu.tscn"
const ICON_SIDE := 128.0
const NAME_FONT_SIZE := 18
const TILE_WIDTH := 170.0
const PREVIEW_SIDE := Vector2i(420, 640)

var _buttons: Dictionary = {}  # hero id -> Button
var _weapon_buttons: Dictionary = {}  # weapon id -> Button
var _heroes: Array[CharacterData] = []
var _first_weapon: WeaponData

@onready var _grid: GridContainer = %Grid
@onready var _preview_holder: PanelContainer = %PreviewHolder
@onready var _panel: CharacterPanel = %CharacterPanel
@onready var _scroll: ScrollContainer = $Margin/VBox/Middle/Scroll
@onready var _weapon_scroll: ScrollContainer = %WeaponScroll
@onready var _weapon_grid: GridContainer = %WeaponGrid
@onready var _characters_tab: Button = %CharactersTab
@onready var _weapons_tab: Button = %WeaponsTab
@onready var _back: Button = %BackButton


func _ready() -> void:
	UiTheme.apply(self)
	UiTheme.swap_background(self)
	AudioHub.get_hub(get_tree()).play_music(&"menu_loop")
	var heroes: Array[CharacterData] = []
	for res in Content.registry.all_of(&"CharacterData"):
		heroes.append(res as CharacterData)
	heroes.sort_custom(func(a: CharacterData, b: CharacterData) -> bool: return a.id < b.id)
	for hero in heroes:
		_add_tile(hero)
	_heroes = heroes
	for weapon in GalleryLogic.all_weapons():
		_add_weapon_tile(weapon)
		if _first_weapon == null:
			_first_weapon = weapon
	_characters_tab.pressed.connect(_show_tab.bind(false))
	_weapons_tab.pressed.connect(_show_tab.bind(true))
	_back.pressed.connect(func() -> void: UiNav.go(get_tree(), MENU_SCENE))
	if not heroes.is_empty():
		_select(heroes[0])
		_buttons[heroes[0].id].grab_focus.call_deferred()
	if "--gallerytab=weapons" in OS.get_cmdline_user_args():  # screenshots: open on the Weapons tab
		_show_tab(true)


func _show_tab(weapons: bool) -> void:
	_characters_tab.button_pressed = not weapons
	_weapons_tab.button_pressed = weapons
	_scroll.visible = not weapons
	_weapon_scroll.visible = weapons
	if weapons:
		if _first_weapon != null:
			_select_weapon(_first_weapon)
	elif not _heroes.is_empty():
		_select(_heroes[0])


func _add_weapon_tile(weapon: WeaponData) -> void:
	var tile := Button.new()
	tile.toggle_mode = true
	tile.custom_minimum_size = Vector2(TILE_WIDTH, ICON_SIDE + 52.0)  # tune-ok
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)  # tune-ok
	for text in [WeaponText.stars(weapon), WeaponText.short_name(weapon, 16), WeaponText.class_label(weapon.weapon_class)]:  # tune-ok
		var label := Label.new()
		label.text = text
		label.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(label)
	tile.add_child(box)
	tile.pressed.connect(_select_weapon.bind(weapon))
	_weapon_grid.add_child(tile)
	_weapon_buttons[weapon.id] = tile


func _select_weapon(weapon: WeaponData) -> void:
	for id in _weapon_buttons:
		_weapon_buttons[id].button_pressed = (id == weapon.id)
	_panel.show_weapon(weapon)
	for child in _preview_holder.get_children():
		child.queue_free()
	var note := Label.new()
	var owner := GalleryLogic.owner_of(weapon, _heroes)
	note.text = "Signature weapon of\n%s\n\n(No 3D model yet.)" % (owner.display_name if owner != null else "nobody")
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 28)  # tune-ok: look only
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_holder.add_child(note)


func _add_tile(hero: CharacterData) -> void:
	var tile := make_tile(hero)
	tile.pressed.connect(_select.bind(hero))
	_grid.add_child(tile)
	_buttons[hero.id] = tile


## One grid tile (icon and name). Also used by the animation screen's character grid.
static func make_tile(hero: CharacterData) -> Button:
	var tile := Button.new()
	tile.toggle_mode = true
	tile.custom_minimum_size = Vector2(TILE_WIDTH, ICON_SIDE + 52.0)  # tune-ok
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)  # tune-ok
	var icon := CharacterIcon.make(hero, ICON_SIDE)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	var label := Label.new()
	label.text = hero.display_name
	label.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	tile.add_child(box)
	return tile


func _select(hero: CharacterData) -> void:
	for id in _buttons:
		_buttons[id].button_pressed = (id == hero.id)
	_panel.show_hero(hero)
	_show_preview(hero)


## Replaces the 3D preview: a SubViewport with a PreviewStage (whole body, slow turntable).
## A skin without a model shows a note instead.
func _show_preview(hero: CharacterData) -> void:
	for child in _preview_holder.get_children():
		child.queue_free()
	var container := SubViewportContainer.new()
	container.stretch = true
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var viewport := SubViewport.new()
	viewport.size = PREVIEW_SIDE
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	_preview_holder.add_child(container)  # in the tree first: the stage measures the model
	var stage := PreviewStage.new()
	viewport.add_child(stage)
	if HeroLooks.has_choice(hero):
		_add_look_button(hero)
	if stage.setup(HeroLooks.chosen(hero), false, true):
		return
	container.queue_free()
	var note := Label.new()
	note.text = "No 3D model for %s yet." % hero.display_name
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 28)  # tune-ok: look only
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_holder.add_child(note)


## "Change look" at the foot of the preview, for heroes with more than one look.
func _add_look_button(hero: CharacterData) -> void:
	var button := Button.new()
	button.name = "LookButton"
	button.text = "Look: %s" % HeroLooks.chosen(hero).display_name
	button.custom_minimum_size = Vector2(300, 56)  # tune-ok
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_END
	button.pressed.connect(_open_looks.bind(hero))
	_preview_holder.add_child(button)


func _open_looks(hero: CharacterData) -> void:
	LookPicker.open(self, hero).closed.connect(func() -> void:
		_select(hero)
		(_buttons[hero.id] as Button).grab_focus()
		for icon in find_children("*", "Control", true, false):
			if icon is CharacterIcon:
				icon.queue_redraw())


## F or gamepad Y opens the looks of the hero shown, as on team select.
func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var wants_looks := (key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F) \
			or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_Y)
	var button := _preview_holder.find_child("LookButton", true, false) as Button
	if wants_looks and button != null and button.is_visible_in_tree() \
			and not get_children().any(func(c: Node) -> bool: return c is LookPicker):
		get_viewport().set_input_as_handled()
		button.pressed.emit()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		UiNav.go(get_tree(), MENU_SCENE)
