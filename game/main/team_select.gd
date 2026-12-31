extends Control
## Team select (docs/plans/ui-menus.md): a grid of heroes, the highlighted one shown large with its
## moves, four numbered places in standing order, two small back-row places, one support place, Start.
## The squad is saved on every change. Layout: team_select.tscn; sizes and times: content/ui/team_select.tres.

const MENU_SCENE := "res://game/main/main_menu.tscn"
const BATTLE_SCENE := "res://game/battle/battle.tscn"
const GOLDEN_ID := &"golden"
const HOVER_ARG := "--hover="
const NO_SUPPORT := "No support move"
const SQUAD_FULL := "Squad is full. Take someone out first."
## Read from disk before the first pick; every pick plays two of them in one frame.
const PICK_SOUNDS: Array[StringName] = [&"ui_hover", &"ui_click", &"ui_confirm", &"ui_back", &"ui_error"]
const WASD := {KEY_W: SIDE_TOP, KEY_A: SIDE_LEFT, KEY_S: SIDE_BOTTOM, KEY_D: SIDE_RIGHT}

var _config := TeamSelectConfig.get_config()
var _front_size := 1
var _back_size := 0
var _support_size := 0
var _slots: Array[CharacterData] = []  # front places, then back, then support; null = empty
var _places: Array[SquadPlace] = []  # one per entry of _slots
var _history: Array[CharacterData] = []  # in the order added, for undo
var _chosen_place := -1  # the place the player selected; -1 = the first empty front place
var _shown: CharacterData
var _hub: AudioHub
var _picker: LookPicker
var _place: MenuPlace
var _quiet := true  # focus set by the screen itself makes no sound
var _leaving := false
var _read_ahead_at := Timer.new()
var _line_up := SquadLineUp.new()
var _lined_up := false
var _line_up_at := Timer.new()
var _view_tween: Tween
var _battle_home := Vector4.ZERO  # the "Battle" button's offsets in the pick view
var _put_away: Array[Control] = []  # what the line-up hid
## The two ways out (tests replace them so no scene changes).
var _cut_to := func(path: String) -> void: TeamBanner.open(self, path, RunSetup.squad, RunSetup.back_row + RunSetup.support)
var _fade_to := func(path: String) -> void: UiNav.go(get_tree(), path)

@onready var _roster: RosterGrid = %Roster
@onready var _view: HeroView = %View
@onready var _ghost: GhostWord = $GhostWord
@onready var _info: HeroInfo = %Info
@onready var _front_box: HBoxContainer = %FrontPlaces
@onready var _back_box: HBoxContainer = %BackPlaces
@onready var _support_box: HBoxContainer = %SupportPlaces
@onready var _start: Button = %StartButton
@onready var _back: Button = %BackButton
@onready var _looks: Button = %LooksButton
@onready var _battle: Button = %BattleButton
@onready var _hints: KeyHints = %KeyHints
@onready var _all_keys := _hints.keyboard_text
@onready var _all_pad := _hints.gamepad_text
@onready var _chips: FilterChips = %FilterChips
@onready var _chip_name: Label = %FilterName


func _ready() -> void:
	UiTheme.apply(self, false)  # the wipe between screens opens on a finished background
	_place = UiTheme.swap_place(self)
	_view.place = _place
	_view.place_index = MenuPlaceConfig.get_config().hero_place
	_view.swaps = true
	_view.closeness = _config.stage_closeness
	_line_up_at.one_shot = true
	_line_up_at.timeout.connect(_open_line_up.bind(false))
	add_child(_line_up_at)
	_read_ahead_at.one_shot = true
	_read_ahead_at.timeout.connect(_read_ahead)
	add_child(_read_ahead_at)
	_hub = AudioHub.get_hub(get_tree())
	_hub.play_music(&"menu_loop")  # same key again does nothing
	if not RunSetup.picked_squad:  # opened on its own: the battle last chosen on the main menu
		RunSetup.choose_battle(SaveStore.golden_chosen())
	_show_battle()
	var registry := Content.registry
	var endless := registry.endless()
	_front_size = maxi(endless.squad_size, 1)
	_back_size = maxi(endless.back_row_size, 0)
	_support_size = maxi(endless.support_size, 0)
	_slots.resize(_front_size + _back_size + _support_size)
	var heroes: Array[CharacterData] = []
	for res in registry.all_of(&"CharacterData"):
		heroes.append(res as CharacterData)
	if not AnimationMapStore.developer_mode():  # unfinished heroes stay out of the shop window
		heroes = heroes.filter(RosterGrid.is_finished)
	_roster.set_heroes(heroes)
	_chips.setup(heroes)
	_chips.picked.connect(_on_filter)
	_chips.named.connect(_on_chip_named)
	_build_places()
	_hub.warm(PICK_SOUNDS)
	_load_squad(registry)
	if _front_full():
		_view.place_index = 0
		_place.claim(self, &"line_up", _view.place_index)
	else:
		_view.place_index = maxi(_target(), 0)
		_place.claim(self, &"pick", _view.place_index)
		_place.solo(_view.place_index)
	_view.model_shown.connect(_on_model_shown)
	add_child(_line_up)
	move_child(_line_up, _view.get_index() + 1)
	_line_up.setup(_place, _front_size)
	_line_up.chosen.connect(_swap_hero)
	_line_up.moved.connect(_hover_sound)
	_battle_home = Vector4(_battle.offset_left, _battle.offset_top, _battle.offset_right, _battle.offset_bottom)
	_info.details_host = %DetailsArea
	_add_subtitles()
	_roster.highlighted.connect(_on_highlighted)
	_roster.chosen.connect(_on_chosen)
	_roster.remove_requested.connect(_on_remove_requested)
	_roster.refused.connect(func(_hero: CharacterData, reason: String) -> void: _refuse(reason))
	_roster.edge_left.connect(_on_edge_left)
	_info.details_opened.connect(func() -> void: UiFx.panel_in(_info.details()))
	_info.details_closed.connect(_sfx.bind(&"ui_back"))
	_start.pressed.connect(_on_start)
	_start.draw.connect(_draw_start)
	_start.focus_entered.connect(_grow_start.bind(true))
	_start.focus_exited.connect(_grow_start.bind(false))
	_back.pressed.connect(_leave)
	_looks.pressed.connect(_open_looks)
	_battle.pressed.connect(_switch_battle)
	for button: Button in [_start, _back, _looks, _battle, _info.details_button()]:
		button.focus_entered.connect(_hover_sound)
	get_viewport().gui_focus_changed.connect(_keep_details_focus)
	_link_focus()
	_show_filter_name(_chips.active)
	_refresh()
	_focus_first()
	UiDrift.arrive([$Title, _back, _roster], [_chips, _chip_name, _battle, _info, _looks, $Places, _start],
			[_hints], Vector2(UiStyle.get_style().enter_slide, 0.0))
	if _front_full():
		_open_line_up(true)
	_quiet = false


func _build_places() -> void:
	for i in _slots.size():
		var place := SquadPlace.new()
		if i < _front_size:
			place.setup(str(i + 1), true)
			_front_box.add_child(place)
		elif i < _front_size + _back_size:
			place.setup("B", false, "Back row")
			_back_box.add_child(place)
		else:
			place.setup("S", false, "Support")
			_support_box.add_child(place)
		place.pressed.connect(_on_place_pressed.bind(i))
		place.right_clicked.connect(_remove.bind(i))
		place.focus_entered.connect(_on_place_focused.bind(i))
		_places.append(place)
	_back_box.visible = _back_size > 0
	_support_box.visible = _support_size > 0


## The squad of the last battle in memory, else the saved one. Heroes that no longer fit (unknown,
## twice, no support move) are left out.
func _load_squad(registry: ContentRegistry) -> void:
	var groups: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray(), PackedStringArray()]
	if RunSetup.squad.is_empty():
		groups = [SaveStore.load_squad(), SaveStore.load_back_row(), SaveStore.load_support()]
		if RunSetup.fixed_encounter == &"golden" and not SaveStore.has_squad():  # first start: its own team
			for hero: CharacterData in registry.encounter(&"golden").party:
				groups[0].append(str(hero.id))
	else:
		var lists := [RunSetup.squad, RunSetup.back_row, RunSetup.support]
		for i in lists.size():
			for hero: CharacterData in lists[i]:
				groups[i].append(str(hero.id))
	var from := 0
	var sizes := [_front_size, _back_size, _support_size]
	for group in groups.size():
		var at := from
		for id in groups[group]:
			var hero := registry.character(StringName(id))
			if at < from + sizes[group] and hero != null and not _slots.has(hero) and _fits(hero, at) \
					and (AnimationMapStore.developer_mode() or RosterGrid.is_finished(hero)):  # no body, no place
				_slots[at] = hero
				_history.append(hero)
				at += 1
		from += sizes[group]


## A hero's battle line is shown under the model while it is said.
func _add_subtitles() -> void:
	var hud := Content.registry.presentation().hud.duplicate() as HudConfig
	hud.subtitle_width = _config.subtitle_width
	hud.subtitle_bottom_hud_hidden = _config.subtitle_bottom
	var strip := SubtitleStrip.new()
	%SubtitleArea.add_child(strip)
	strip.setup(hud, Content.registry.subtitles(), null, _hub)


func _is_support_place(at: int) -> bool:
	return at >= _front_size + _back_size


func _fits(hero: CharacterData, at: int) -> bool:
	return not _is_support_place(at) or hero.can_be_support()


## Where the next hero goes: the selected place, else the first empty front place; -1 = no room.
func _target() -> int:
	if _chosen_place >= 0:
		return _chosen_place
	for i in _front_size:
		if _slots[i] == null:
			return i
	return -1


func _front_full() -> bool:
	return not _slots.slice(0, _front_size).has(null)


func _on_chosen(hero: CharacterData) -> void:
	if _info.details() != null:
		return
	var at := _slots.find(hero)
	if at >= 0:
		_remove(at)
		return
	var to := _target()
	if to < 0:
		_roster.tile(hero.id).shake()
		_refuse(SQUAD_FULL)
		return
	if not _fits(hero, to):
		_roster.tile(hero.id).shake()
		_refuse(NO_SUPPORT)
		return
	var was_full := _front_full()
	_history.erase(_slots[to])
	_slots[to] = hero
	_history.append(hero)
	_chosen_place = -1
	_sfx(&"ui_confirm")
	_say_battle_line(hero)
	_changed()
	_places[to].pop()
	_roster.tile(hero.id).stamp()
	_celebrate(hero, to)
	if _front_full():
		_focus_quietly(_start)
		if not was_full:
			_flash_start()
		if is_inside_tree():
			_line_up_at.start(UiStyle.get_style().lineup_wait)


func _on_place_pressed(at: int) -> void:
	if _lined_up:  # back row and support are filled from the roster
		_close_line_up(0)
		_chosen_place = at
		_refresh()
		_to_roster()
	if _slots[at] != null:
		_remove(at)
	else:
		_sfx(&"ui_click")
	_chosen_place = at
	_refresh()


func _on_remove_requested(hero: CharacterData) -> void:
	var at := _slots.find(hero)
	if at >= 0:
		_remove(at)


func _remove(at: int) -> void:
	var hero := _slots[at]
	if hero == null:
		return
	if at < _front_size and hero.id == _place.standing(at):
		_place.dismiss(at, UiStyle.get_style().pick_leave_time)
	_slots[at] = null
	_history.erase(hero)
	_chosen_place = -1
	_sfx(&"ui_denied")
	_changed()


func _undo() -> void:
	if not _history.is_empty():
		_remove(_slots.find(_history.back()))


func _refuse(reason: String) -> void:
	_sfx(&"ui_error")
	_view.set_note(reason)


func _changed() -> void:
	RunSetup.squad.clear()  # the save is the truth until Start
	RunSetup.back_row.clear()
	RunSetup.support.clear()
	_save()
	_refresh()
	if not _front_full():
		_line_up_at.stop()
		if _lined_up:
			_close_line_up(maxi(_target(), 0))
			_to_roster()


func _heroes_in(from: int, count: int) -> Array[CharacterData]:
	var out: Array[CharacterData] = []
	for hero in _slots.slice(from, from + count):
		if hero != null:
			out.append(hero)
	return out


func _save() -> void:
	var groups: Array[PackedStringArray] = []
	for group in [[0, _front_size], [_front_size, _back_size], [_front_size + _back_size, _support_size]]:
		var ids := PackedStringArray()
		for hero in _heroes_in(group[0], group[1]):
			ids.append(str(hero.id))
		groups.append(ids)
	SaveStore.save_squad(groups[0], groups[1], groups[2])


func _refresh() -> void:
	var target := _target()
	var badges := {}
	for i in _places.size():
		_places[i].set_hero(_slots[i])
		_places[i].is_target = i == target
		if _slots[i] != null:
			badges[_slots[i].id] = _places[i].mark
	_roster.set_badges(badges)
	var support_wanted := target >= 0 and _is_support_place(target)
	for hero in _roster.heroes():
		var blocked := support_wanted and not _slots.has(hero) and not hero.can_be_support()
		_roster.set_blocked(hero.id, NO_SUPPORT if blocked else "")
	var missing := _slots.slice(0, _front_size).count(null)
	_start.disabled = missing > 0
	_start.theme_type_variation = &"SlantButtonOff" if _start.disabled else &"SlantButtonMain"
	_start.text = "Start battle" if missing == 0 else "Pick %d more" % missing
	_show_note()
	if missing == 0 and _read_ahead_at.is_stopped() and is_inside_tree():
		_read_ahead_at.start(TeamBannerConfig.get_config().read_ahead_wait)


## The front is full: the battle is read from disk while the player still looks around.
func _read_ahead() -> void:
	if _front_full():
		TeamBanner.read_ahead(BATTLE_SCENE, _slots.filter(func(hero: CharacterData) -> bool: return hero != null))


func _exit_tree() -> void:
	TeamBanner.stop_reading()


func _show_note() -> void:
	var blocked := _shown != null and _roster.tile(_shown.id) != null and not _roster.tile(_shown.id).reason.is_empty()
	_view.set_note(NO_SUPPORT if blocked else "")


func _show(hero: CharacterData) -> void:
	if hero != _shown:
		_set_place(hero)
	_shown = hero
	if not _lined_up:
		_show_model(hero)
	_info.show_hero(hero)
	_hub.warm([_battle_line(hero)])  # read before the pick needs it
	_looks.visible = HeroLooks.has_choice(hero)
	if _looks.visible:
		_looks.text = "Looks %d" % hero.skins.size()
	_hints.show_texts(LookPicker.hints_for(hero, _all_keys), LookPicker.hints_for(hero, _all_pad))
	_show_note()


## The hero stands on the place being filled, or on their own when they are in the squad.
func _show_model(hero: CharacterData) -> void:
	var at := _slots.find(hero)
	if at < 0 or at >= _front_size:
		var to := _target()
		at = to if to >= 0 and to < _front_size else _view.place_index
	if at != _view.place_index:
		_view.place_index = at
		if _place.standing(at) != hero.id:
			_view.show_hero(null)  # whoever was left there goes, and the view makes this one anew
	elif _view.hero() == hero and _place.standing(at) != hero.id:
		_view.show_hero(null)  # taken out of the squad and highlighted again
	_view.show_hero(hero)
	if _place.standing(at) == hero.id:
		_on_model_shown(hero)


## The camera goes to the hero once they are there; until then the one before stays.
func _on_model_shown(_hero: CharacterData) -> void:
	if _lined_up:
		return
	_place.solo(_view.place_index)
	_place.go_to(&"pick", _view.place_index)
	for i in _front_size:
		_place.set_ring(i, _slots[i] == null and i != _view.place_index)


## A picked hero lights up and plays their ready clip once.
func _celebrate(hero: CharacterData, at: int) -> void:
	if at >= _front_size or _view.place_index != at:
		return
	if _place.standing(at) != hero.id:
		_view.show_hero(null)
		_view.show_hero(hero)
		return
	var style := UiStyle.get_style()
	_place.flash(at, style.pick_flash_time)
	var model := _place.model_at(at)
	var player: AnimationPlayer = null
	if model != null:
		player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skin := HeroLooks.chosen(hero).worn()
	var clip: StringName = skin.moments.get(&"ready", &"")
	if player == null or clip == &"" or not player.has_animation(clip):
		return
	var idle := player.current_animation
	player.play(clip, style.pick_clip_blend)
	player.queue(idle)


## What the pick view shows and the line-up does not.
func _pick_parts() -> Array[Control]:
	return [_roster, _chips, _chip_name, _info, _looks, _view, _ghost, _front_box, %SubtitleArea]


func _open_line_up(at_once: bool) -> void:
	if _lined_up or _leaving or not _front_full() or _picker != null:
		return
	if _info.details() != null:
		_info.details().close()
	_lined_up = true
	_view.set_process(false)  # nothing of the roster's loads lands on a place now
	_put_away = _pick_parts().filter(func(part: Control) -> bool: return part.visible)
	_fade_parts(0.0, 0.0 if at_once else UiStyle.get_style().lineup_fade, 0.0)
	_place.solo(-1)
	for i in _front_size:
		_place.set_ring(i, false)
	_place.go_to(&"line_up", _view.place_index)
	var squad: Array[CharacterData] = []
	squad.assign(_slots.slice(0, _front_size))
	_line_up.open(squad)
	_move_battle(true)
	_hints.show_texts("Left / Right  choose a hero      Space  swap them      Backspace  undo      Esc  back",
			"A  swap them      X  undo      Menu  start      B  back")
	_link_line_up()
	_focus_quietly(_start)


## Back to the roster, at front place `at`.
func _close_line_up(at: int) -> void:
	_lined_up = false
	var style := UiStyle.get_style()
	_line_up.close()
	_view.set_process(true)
	_view.place_index = at
	_place.solo(at)
	_place.go_to(&"pick", at)
	_fade_parts(1.0, style.lineup_fade, style.lineup_roster_after)
	_move_battle(false)
	_link_focus()
	_show_filter_name(_chips.active)
	_hints.show_texts(_all_keys, _all_pad)
	_shown = null


## Bottom left in the line-up, top right beside the filters otherwise.
func _move_battle(down: bool) -> void:
	_battle.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if down else Control.PRESET_TOP_RIGHT)
	var at := _battle_home
	if down:
		var left: float = $Places.offset_left
		var top := -UiStyle.get_style().lineup_battle_bottom
		at = Vector4(left, top, left + _battle_home.z - _battle_home.x, top + _battle_home.w - _battle_home.y)
	_battle.offset_left = at.x
	_battle.offset_top = at.y
	_battle.offset_right = at.z
	_battle.offset_bottom = at.w


func _swap_hero(at: int) -> void:
	var hero := _slots[at]
	_sfx(&"ui_click")
	_close_line_up(at)
	_chosen_place = at
	_refresh()
	if hero != null and _roster.tile(hero.id) != null:
		_roster.focus_hero(hero.id)
	else:
		_roster.focus_hero()


func _fade_parts(to: float, time: float, delay: float) -> void:
	if _view_tween != null:
		_view_tween.kill()
	var parts := _put_away
	for part in parts:
		if to > 0.0:
			part.visible = true
	if not is_inside_tree() or time <= 0.0:
		for part in parts:
			part.modulate.a = to
			part.visible = to > 0.0
		return
	_view_tween = create_tween().set_parallel()
	for part in parts:
		_view_tween.tween_property(part, "modulate:a", to, time).set_delay(delay)
	if to <= 0.0:
		_view_tween.chain().tween_callback(func() -> void:
			for part in parts:
				part.visible = false)


func _link_line_up() -> void:
	var spots := _line_up.spots()
	for i in spots.size():
		var bottom := _start.get_path()
		_neighbors(spots[i], spots[wrapi(i - 1, 0, spots.size())], spots[(i + 1) % spots.size()], _back, _start)
		spots[i].focus_neighbor_bottom = bottom
	_neighbors(_start, spots.back(), spots.front(), spots.back(), _start)
	var extras := _places.slice(_front_size)
	var under: Control = extras[0] if not extras.is_empty() else _start
	_neighbors(_battle, _battle, spots.front(), _back, under)
	_neighbors(_back, _back, spots.front(), _back, spots.front())
	for i in extras.size():
		var left: Control = extras[i - 1] if i > 0 else _battle
		var right: Control = extras[i + 1] if i + 1 < extras.size() else _start
		_neighbors(extras[i], left, right, _battle, extras[i])
	if not extras.is_empty():
		_start.focus_neighbor_bottom = extras.back().get_path()


func _draw_start() -> void:
	if not _start.has_focus() or _start.disabled:
		return
	Slant.frame(_start, Rect2(Vector2.ZERO, _start.size), Color.WHITE, UiStyle.get_style().start_frame_width)


func _grow_start(on: bool) -> void:
	var style := UiStyle.get_style()
	_start.offset_transform_enabled = true
	_start.offset_transform_scale = Vector2.ONE * (style.start_grow if on else 1.0)
	_start.queue_redraw()


## The place around the hero follows at once, before the model does: name, colour, and the way it all moves.
func _set_place(hero: CharacterData) -> void:
	var heroes := _roster.heroes()
	var side := 1.0 if _shown == null or heroes.find(hero) > heroes.find(_shown) else -1.0
	_view.swap_side = side
	_ghost.show_word(hero.display_name.get_slice(" ", 0).to_upper(), side)
	var color := UiStyle.get_style().backdrop_tint
	if not hero.elements.is_empty():
		color = color.lerp(AttributeIcons.get_icons().colour_of(hero.elements[0]), _config.backdrop_share)
	_place.set_tint(color)


func _on_highlighted(hero: CharacterData) -> void:
	if _info.details() != null:
		return
	_show(hero)
	_hover_sound()
	_link_tile(hero)


## Where "back to the grid" leads from the places, the side buttons and the chips.
func _link_tile(hero: CharacterData) -> void:
	var tile := _roster.tile(hero.id).get_path()
	for chip in _chips.chips():
		chip.focus_neighbor_bottom = tile
	_back.focus_neighbor_bottom = tile
	for place in _places:
		place.focus_neighbor_top = tile
	_looks.focus_neighbor_left = tile
	_battle.focus_neighbor_bottom = tile
	_info.details_button().focus_neighbor_left = _looks.get_path() if _looks.visible else tile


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
	_chip_name.visible = _chips.visible


func _on_place_focused(at: int) -> void:
	if _slots[at] != null:
		_show(_slots[at])
	_hover_sound()


func _on_edge_left(side: Side) -> void:
	if side == SIDE_RIGHT:
		(_looks if _looks.visible else _info.details_button()).grab_focus()
	elif side == SIDE_BOTTOM:
		_places[maxi(_target(), 0)].grab_focus()
	elif side == SIDE_TOP:
		(_chips.chip(_chips.active) if _chips.visible else _battle).grab_focus()


func _link_focus() -> void:
	for i in _places.size():
		var place := _places[i]
		place.focus_neighbor_left = _places[maxi(i - 1, 0)].get_path()
		place.focus_neighbor_right = _places[i + 1].get_path() if i + 1 < _places.size() else _start.get_path()
		place.focus_neighbor_bottom = place.get_path()
	var details := _info.details_button()
	var first_chip: Control = _chips.chips()[0] if _chips.visible else _battle
	var last_chip: Control = _chips.chips().back() if _chips.visible else _back
	_chips.link(_back, _battle)
	_neighbors(_back, _back, first_chip, _back, _roster.tile(_roster.heroes()[0].id))
	_neighbors(_battle, last_chip, _battle, _battle, _roster.tile(_roster.heroes()[0].id))
	_neighbors(_looks, _looks, details, _battle, _start)
	_neighbors(details, _looks, details, _battle, _start)
	_neighbors(_start, _places.back(), _start, details, _start)


func _neighbors(control: Control, left: Control, right: Control, top: Control, bottom: Control) -> void:
	control.focus_neighbor_left = left.get_path()
	control.focus_neighbor_right = right.get_path()
	control.focus_neighbor_top = top.get_path()
	control.focus_neighbor_bottom = bottom.get_path()


## Start when the squad is full, else the first hero of the squad, else the first tile.
func _focus_first() -> void:
	var picked := _heroes_in(0, _slots.size())
	var first: StringName = &""
	for hero in _roster.heroes():
		if picked.has(hero):
			first = hero.id
			break
	for arg in OS.get_cmdline_user_args():  # for screenshots: --hover=<hero id>
		if arg.begins_with(HOVER_ARG):
			_roster.focus_hero(StringName(arg.trim_prefix(HOVER_ARG)))
			return
	for hero in picked:  # the hero who stands in the place stays
		if hero.id == _place.standing(_view.place_index):
			first = hero.id
	_roster.focus_hero(first)
	if _front_full():
		_start.grab_focus()


func _focus_quietly(control: Control) -> void:
	_quiet = true
	control.grab_focus()
	_quiet = false


func _flash_start() -> void:
	_start.modulate = Color.WHITE * _config.start_flash
	_start.modulate.a = 1.0
	_start.create_tween().tween_property(_start, "modulate", Color.WHITE, _config.start_flash_time)


func _sfx(key: StringName) -> void:
	_hub.play_sfx(key)


func _hover_sound() -> void:
	if not _quiet:
		_sfx(&"ui_hover")


func _say_battle_line(hero: CharacterData) -> void:
	var key := _battle_line(hero)
	if key != &"":
		_sfx(key)


## The sound key of the line a hero says when picked, or empty.
func _battle_line(hero: CharacterData) -> StringName:
	var skin := HeroLooks.chosen(hero)
	return StringName(skin.moment_voice_sounds.get(&"battle_start", &"")) if skin != null else &""


func _show_battle() -> void:
	_battle.text = "Battle: Golden" if RunSetup.fixed_encounter == GOLDEN_ID else "Battle: Endless"


func _switch_battle() -> void:
	var golden := RunSetup.fixed_encounter != GOLDEN_ID
	SaveStore.save_golden_chosen(golden)
	RunSetup.choose_battle(golden)
	_show_battle()


func _open_looks() -> void:
	var hero := _shown
	if _picker != null or not HeroLooks.has_choice(hero):
		return
	var from := get_viewport().gui_get_focus_owner()
	var dim: Array[Control] = [_roster, $Places, _start, _back, _battle, _chips, _chip_name, _hints, $Title]
	_picker = LookPicker.open(self, hero, _view, _info, dim, [_looks])
	_picker.closed.connect(func() -> void:
		_picker = null
		if from != null:
			_focus_quietly(from)
		_show(hero)
		for icon in _roster.tile(hero.id).find_children("*", "Control", true, false):
			(icon as Control).queue_redraw()
		for place in _places:
			place.refresh_look())


func _open_details() -> void:
	if _shown != null:
		_sfx(&"ui_click")
		_info.open_details()


## A panel on top keeps the focus: the mouse passing over a tile must not take it away.
func _keep_details_focus(control: Control) -> void:
	var details := _info.details()
	if details != null and details.is_inside_tree() and control != details and not details.is_ancestor_of(control):
		details.grab_focus.call_deferred()


func _on_start() -> void:
	if _leaving or not _front_full():
		return
	_leaving = true
	RunSetup.squad = _heroes_in(0, _front_size)
	RunSetup.back_row = _heroes_in(_front_size, _back_size)
	RunSetup.support = _heroes_in(_front_size + _back_size, _support_size)
	_save()
	_sfx(&"ui_confirm")
	RunSetup.rng_seed = randi()
	_cut_to.call(BATTLE_SCENE)


func _leave() -> void:
	_fade_to.call(MENU_SCENE)


## WASD and the d-pad's partners: one step of the highlight from wherever it is.
func _step(side: Side) -> void:
	var from := get_viewport().gui_get_focus_owner()
	if from is RosterGrid.Tile:
		_roster.move_focus(side, (from as RosterGrid.Tile).hero.id)
	elif from != null:
		var to := from.find_valid_focus_neighbor(side)
		if to != null:
			to.grab_focus()


func _to_roster() -> void:
	var last := _roster.highlighted_hero()
	_roster.focus_hero(last.id if last != null else &"")


## The screen's own buttons (see the plan's button table). Seen before the focused control, so Tab
## does not move the focus.
func _input(event: InputEvent) -> void:
	if _picker != null or _leaving:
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
	elif code == KEY_BACKSPACE or button == JOY_BUTTON_X:
		_undo()
	elif code == KEY_F or button == JOY_BUTTON_Y:
		if not _lined_up:
			_open_looks()
	elif (code == KEY_Q or button == JOY_BUTTON_LEFT_SHOULDER or code == KEY_E or button == JOY_BUTTON_RIGHT_SHOULDER
			or button == JOY_BUTTON_BACK) and _lined_up:
		return
	elif code == KEY_Q or button == JOY_BUTTON_LEFT_SHOULDER:
		_to_roster()
	elif code == KEY_E or button == JOY_BUTTON_RIGHT_SHOULDER:
		_places[maxi(_target(), 0)].grab_focus()
	elif button == JOY_BUTTON_START:
		if _front_full():
			_on_start()
		else:
			_refuse(_start.text)
	elif button == JOY_BUTTON_BACK or event.is_action_pressed(&"ui_focus_next") \
			or event.is_action_pressed(&"ui_focus_prev"):
		if _lined_up:
			return
		_open_details()
	elif event.is_action_pressed(&"ui_accept") and _start.has_focus() and _start.disabled:
		_refuse(_start.text)
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _picker == null and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()
