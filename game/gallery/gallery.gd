class_name Gallery
extends Control
## Collection: every hero and weapon, built from team select's parts (roster grid, large live hero on a stage
## in the element's colour, info panel with Details, looks panel). Same keys as team select; Q and E switch the two tabs.

const MENU_SCENE := "res://game/main/main_menu.tscn"
const HOVER_ARG := "--hover="
const ICON_SIDE := 128.0
const NAME_FONT_SIZE := 20
const TILE_WIDTH := 170.0
const WEAPON_COLUMNS := 3
const WEAPON_KEYS := "WASD  move      Q  E  heroes or weapons      Esc  back"
const WEAPON_PAD := "LB  RB  heroes or weapons      B  back"
const WASD := {KEY_W: SIDE_TOP, KEY_A: SIDE_LEFT, KEY_S: SIDE_BOTTOM, KEY_D: SIDE_RIGHT}

var _config := TeamSelectConfig.get_config()
var _heroes: Array[CharacterData] = []
var _weapon_buttons: Dictionary = {}  # weapon id -> Button
var _weapon: WeaponData  # the one shown
var _shown: CharacterData
var _on_stage: CharacterData  # the hero in the large view: the one shown, or the shown weapon's owner
var _place: MenuPlace
var _weapon_mark := GridMark.new()
var _weapons_open := false
var _hub: AudioHub
var _picker: LookPicker
var _quiet := true  # focus set by the screen itself makes no sound
## The way out (tests replace it so no scene changes).
var _fade_to := func(path: String) -> void: UiNav.go(get_tree(), path)

@onready var _roster: RosterGrid = %Roster
@onready var _ghost: GhostWord = $GhostWord
@onready var _view: HeroView = %View
@onready var _info: HeroInfo = %Info
@onready var _looks: Button = %LooksButton
@onready var _back: Button = %BackButton
@onready var _characters_tab: Button = %CharactersTab
@onready var _weapons_tab: Button = %WeaponsTab
@onready var _weapon_scroll: ScrollContainer = %WeaponScroll
@onready var _weapon_grid: GridContainer = %WeaponGrid
@onready var _weapon_margin: MarginContainer = %WeaponMargin
@onready var _weapon_view: VBoxContainer = %WeaponView
@onready var _weapon_owner: Label = %WeaponOwner
@onready var _weapon_panel: CharacterPanel = %WeaponPanel
@onready var _chips: FilterChips = %FilterChips
@onready var _chip_name: Label = %FilterName
@onready var _hints: KeyHints = %KeyHints
@onready var _hero_keys := _hints.keyboard_text
@onready var _hero_pad := _hints.gamepad_text


func _ready() -> void:
	UiTheme.apply(self, false)  # the wipe opens on a finished background
	_place = UiTheme.swap_place(self)
	_view.place = _place
	_view.place_index = MenuPlaceConfig.get_config().hero_place
	var standing := _place.standing(_view.place_index)
	_place.claim(self, &"page", _view.place_index)
	_view.swaps = true
	_view.flashes = true
	_view.closeness = _config.page_closeness
	_view.headroom = _config.page_headroom
	_view.side_fade = _config.page_side_fade
	_hub = AudioHub.get_hub(get_tree())
	_hub.play_music(&"menu_loop")
	var heroes: Array[CharacterData] = []
	for res in Content.registry.all_of(&"CharacterData"):
		heroes.append(res as CharacterData)
	_roster.set_heroes(heroes)
	_heroes = _roster.heroes()
	_chips.setup(heroes)
	_chips.picked.connect(_on_filter)
	_chips.named.connect(_on_chip_named)
	_weapon_grid.columns = WEAPON_COLUMNS
	for gap in ["h_separation", "v_separation"]:
		_weapon_grid.add_theme_constant_override(gap, _config.tile_gap)
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		_weapon_margin.add_theme_constant_override(side, _config.grid_padding)
	_weapon_margin.add_child(_weapon_mark)  # after the grid: over the tiles, scrolling along
	for weapon in GalleryLogic.all_weapons():
		_add_weapon_tile(weapon)
	_info.details_host = %DetailsArea
	_roster.highlighted.connect(_on_highlighted)
	_roster.chosen.connect(func(_hero: CharacterData) -> void: _open_details())
	_roster.edge_left.connect(_on_edge_left)
	_info.details_opened.connect(func() -> void:
		UiFx.panel_in(_info.details())
		_dim_hero(_config.page_details_dim))
	_info.details_closed.connect(func() -> void:
		_sfx(&"ui_back")
		_dim_hero(1.0))
	_looks.pressed.connect(_open_looks)
	_back.pressed.connect(_leave)
	_characters_tab.pressed.connect(_switch_tab.bind(false))
	_weapons_tab.pressed.connect(_switch_tab.bind(true))
	for tab: Button in [_characters_tab, _weapons_tab]:  # the open tab is a gold outline; solid gold is the highlight
		tab.theme_type_variation = &"SlantButtonTab"
		tab.focus_entered.connect(func() -> void: tab.theme_type_variation = &"SlantButton")
		tab.focus_exited.connect(func() -> void: tab.theme_type_variation = &"SlantButtonTab")
	for button: Button in [_back, _looks, _characters_tab, _weapons_tab, _info.details_button()]:
		button.focus_entered.connect(_hover_sound)
	get_viewport().gui_focus_changed.connect(_keep_details_focus)
	_link_focus()
	_show_filter_name(_chips.active)
	_show_tab("--gallerytab=weapons" in OS.get_cmdline_user_args())  # screenshots: open on the Weapons tab
	if _roster.tile(standing) != null and not _weapons_open:  # the hero who stands in the place stays
		_quiet = true
		_roster.focus_hero(standing)
	for arg in OS.get_cmdline_user_args():  # for screenshots: --hover=<hero id>
		if arg.begins_with(HOVER_ARG):
			_roster.focus_hero(StringName(arg.trim_prefix(HOVER_ARG)))
	UiDrift.arrive([$Title, _back, _characters_tab, _weapons_tab, _roster, _weapon_scroll],
			[_chips, _chip_name, _info, _weapon_panel, _looks], [_hints],
			Vector2(UiStyle.get_style().enter_slide, 0.0))
	for i in _heroes.size():
		UiFx.pop_in(_roster.tile(_heroes[i].id), minf(i * _config.pop_stagger, _config.pop_total))
	_quiet = false


func _switch_tab(weapons: bool) -> void:
	_sfx(&"ui_click")
	_show_tab(weapons)


## Shows one tab and puts the highlight on its grid.
func _show_tab(weapons: bool) -> void:
	var was_quiet := _quiet
	_quiet = true
	_weapons_open = weapons
	_characters_tab.button_pressed = not weapons
	_weapons_tab.button_pressed = weapons
	for control: Control in [_roster, _info, %DetailsArea]:
		control.visible = not weapons
	for control: Control in [_weapon_scroll, _weapon_view, _weapon_panel]:
		control.visible = weapons
	if weapons:
		_hints.show_texts(WEAPON_KEYS, WEAPON_PAD)
	else:
		_show_hero_hints()
	var filters := not weapons and not _chips.chips().is_empty()
	_chips.visible = filters
	_chip_name.visible = filters
	_looks.visible = not weapons and _shown != null and HeroLooks.has_choice(_shown)
	if weapons:
		var id: StringName = _weapon.id if _weapon != null else &""
		if not _weapon_buttons.is_empty():
			(_weapon_buttons.get(id, _weapon_buttons.values()[0]) as Button).grab_focus()
	else:
		var last := _roster.highlighted_hero()
		_roster.focus_hero(last.id if last != null else &"")
		if _shown != null:
			_set_stage(_shown, -1.0)  # after the weapons tab its last owner still stands there
	_quiet = was_quiet


## One weapon tile. The highlight shows it.
func _add_weapon_tile(weapon: WeaponData) -> void:
	var tile := WeaponTile.new(weapon, GalleryLogic.owner_of(weapon, _heroes))
	tile.pressed.connect(func() -> void:
		_select_weapon(weapon)
		_weapon_mark.flash())
	tile.focus_entered.connect(func() -> void:
		_select_weapon(weapon)
		_hover_sound())
	_weapon_grid.add_child(tile)
	_weapon_buttons[weapon.id] = tile


func _select_weapon(weapon: WeaponData) -> void:
	var ids := _weapon_buttons.keys()
	var side := 1.0 if _weapon == null or ids.find(weapon.id) > ids.find(_weapon.id) else -1.0
	_weapon = weapon
	for id: StringName in _weapon_buttons:
		(_weapon_buttons[id] as Button).set_pressed_no_signal(id == weapon.id)
	_weapon_mark.go_to(_weapon_buttons[weapon.id])
	_weapon_panel.show_weapon(weapon)
	var owner_hero := GalleryLogic.owner_of(weapon, _heroes)
	var edge := UiStyle.get_style().text_dim
	if owner_hero != null and not owner_hero.elements.is_empty():
		edge = AttributeIcons.get_icons().colour_of(owner_hero.elements[0])
	var box := _config.panel_box(edge, 0)  # the same coloured edge as the hero's panel
	box.border_width_left = _config.info_edge_width
	_weapon_panel.add_theme_stylebox_override("panel", box)
	_set_stage(owner_hero, side)
	_weapon_owner.text = "Signature weapon of %s" % owner_hero.display_name if owner_hero != null else ""


## The hero steps back behind the open kit text.
func _dim_hero(to: float) -> void:
	_place.dim(to)


## Puts `hero` on the stage: the large model, the faint name behind and the light of their element, all moving to
## `side` (1 = the new one comes in from the right).
func _set_stage(hero: CharacterData, side: float) -> void:
	if hero != _on_stage:
		_on_stage = hero
		_view.swap_side = side
		_ghost.show_word(RosterGrid.short_name(hero).to_upper() if hero != null else "", side)
		var color := UiStyle.get_style().backdrop_tint
		if hero != null and not hero.elements.is_empty():
			color = color.lerp(AttributeIcons.get_icons().colour_of(hero.elements[0]), _config.backdrop_share)
		_place.set_tint(color)
	_view.show_hero(hero)


## One grid tile (icon and name). Used by the animation screen's character grid.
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


func _on_highlighted(hero: CharacterData) -> void:
	if _info.details() != null:
		return
	_show(hero)
	_hover_sound()
	_link_tile(hero)


func _show(hero: CharacterData) -> void:
	_set_stage(hero, 1.0 if _shown == null or _heroes.find(hero) > _heroes.find(_shown) else -1.0)
	_shown = hero
	_info.show_hero(hero)
	_looks.visible = not _weapons_open and HeroLooks.has_choice(hero)
	if _looks.visible:
		_looks.text = "Looks %d" % hero.skins.size()
	if not _weapons_open:
		_show_hero_hints()


## Where "back to the grid" leads from the side buttons, the tabs and the chips.
func _link_tile(hero: CharacterData) -> void:
	var tile := _roster.tile(hero.id).get_path()
	for chip in _chips.chips():
		chip.focus_neighbor_bottom = tile
	for button: Button in [_back, _characters_tab, _weapons_tab]:
		button.focus_neighbor_bottom = tile
	_looks.focus_neighbor_left = tile
	_looks.focus_neighbor_top = tile
	_info.details_button().focus_neighbor_left = _looks.get_path() if _looks.visible else tile


func _link_focus() -> void:
	var first_chip: Control = _chips.chips()[0] if _chips.visible else _weapons_tab
	_chips.link(_weapons_tab, _chips.chips().back() if _chips.visible else _weapons_tab)
	_back.focus_neighbor_right = _characters_tab.get_path()
	_characters_tab.focus_neighbor_left = _back.get_path()
	_characters_tab.focus_neighbor_right = _weapons_tab.get_path()
	_weapons_tab.focus_neighbor_left = _characters_tab.get_path()
	_weapons_tab.focus_neighbor_right = first_chip.get_path()
	var details := _info.details_button()
	_looks.focus_neighbor_right = details.get_path()


func _on_edge_left(side: Side) -> void:
	if side == SIDE_RIGHT:
		(_looks if _looks.visible else _info.details_button()).grab_focus()
	elif side == SIDE_TOP:
		(_chips.chip(_chips.active) if _chips.visible else _characters_tab).grab_focus()


func _on_filter(id: StringName) -> void:
	_sfx(&"ui_click")
	_roster.set_filter(id)
	_show_filter_name(id)
	var shown := _roster.shown_heroes()
	_link_tile(_shown if shown.has(_shown) else shown[0])


func _on_chip_named(id: StringName) -> void:
	_show_filter_name(id)
	_hover_sound()


func _show_filter_name(id: StringName) -> void:
	_chip_name.text = "All heroes" if id == &"" else AttributeIcons.get_icons().name_of(id)


func _sfx(key: StringName) -> void:
	_hub.play_sfx(key)


func _hover_sound() -> void:
	if not _quiet:
		_sfx(&"ui_hover")


func _open_looks() -> void:
	var hero := _shown
	if _weapons_open or _picker != null or hero == null or not HeroLooks.has_choice(hero):
		return
	var from := get_viewport().gui_get_focus_owner()
	var dim: Array[Control] = [_roster, _back, _characters_tab, _weapons_tab, _chips, _chip_name, _hints, $Title]
	_view.swap_side = 1.0  # a new look always slides in from the right
	_picker = LookPicker.open(self, hero, _view, _info, dim, [_looks])
	_picker.closed.connect(func() -> void:
		_picker = null
		if from != null:
			_quiet = true
			from.grab_focus()
			_quiet = false
		_show(hero)
		for icon in _roster.tile(hero.id).find_children("*", "Control", true, false):
			(icon as Control).queue_redraw())


func _open_details() -> void:
	if not _weapons_open and _shown != null:
		_sfx(&"ui_click")
		_info.open_details()


## A panel on top keeps the focus: the mouse passing over a tile must not take it away.
func _keep_details_focus(control: Control) -> void:
	var details := _info.details()
	if details != null and details.is_inside_tree() and control != details and not details.is_ancestor_of(control):
		details.grab_focus.call_deferred()


func _leave() -> void:
	_fade_to.call(MENU_SCENE)


## WASD: one step of the highlight from wherever it is.
func _step(side: Side) -> void:
	var from := get_viewport().gui_get_focus_owner()
	if from is RosterGrid.Tile:
		_roster.move_focus(side, (from as RosterGrid.Tile).hero.id)
	elif from != null:
		var to := from.find_valid_focus_neighbor(side)
		if to != null:
			to.grab_focus()


func _show_hero_hints() -> void:
	_hints.show_texts(LookPicker.hints_for(_shown, _hero_keys), LookPicker.hints_for(_shown, _hero_pad))


## The screen's own buttons, as on team select. Seen before the focused control, so Tab does not
## move the focus.
func _input(event: InputEvent) -> void:
	if _picker != null:
		return
	var pad := event as InputEventJoypadButton
	if _info.details() != null:  # the panel handles the rest itself
		if pad != null and pad.pressed and pad.button_index == JOY_BUTTON_BACK:
			_info.details().close()
			get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	var code := KEY_NONE
	if key != null and key.pressed:
		code = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	var button := pad.button_index if pad != null and pad.pressed else JOY_BUTTON_INVALID
	if WASD.has(code):
		_step(WASD[code])
	elif key != null and key.echo:
		return
	elif code == KEY_F or button == JOY_BUTTON_Y:
		_open_looks()
	elif code == KEY_Q or button == JOY_BUTTON_LEFT_SHOULDER:
		if _weapons_open:
			_switch_tab(false)
	elif code == KEY_E or button == JOY_BUTTON_RIGHT_SHOULDER:
		if not _weapons_open:
			_switch_tab(true)
	elif button == JOY_BUTTON_BACK or event.is_action_pressed(&"ui_focus_next") \
			or event.is_action_pressed(&"ui_focus_prev"):
		_open_details()
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _picker == null and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()
