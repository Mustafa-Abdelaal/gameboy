class_name RunSquadPickScreen
extends RunScreen
## Before a run: pick the starting squad from the fixed starting roster (exactly the starting squad size).
## A roster of portraits, the highlighted hero large in 3D with rarity, attributes and moves, and the picks in
## numbered places. Random fills them by chance; the last pick is remembered. Then the run starts.
## Built from team select's parts; sizes and colours: hub_presentation.tres and team_select.tres.

const WASD := {KEY_W: SIDE_TOP, KEY_A: SIDE_LEFT, KEY_S: SIDE_BOTTOM, KEY_D: SIDE_RIGHT}
const KEYS := "Space  add or remove      Backspace  undo      Tab  details      Esc  back"
const PAD := "A  add or remove      X  undo      View  details      Menu  start      B  back"

var _cfg: HubPresentationConfig
var _select := TeamSelectConfig.get_config()
var _profile: MetaProfile
var _size := 0
var _slots: Array[CharacterData] = []  # in place order; null = empty
var _places: Array[SquadPlace] = []
var _history: Array[CharacterData] = []  # in the order added, for undo
var _run_views := {}  # hero id -> copy of the hero carrying the run's stats
var _shown: CharacterData
var _hub: AudioHub
var _roster := RosterGrid.new()
var _view := HeroView.new()
var _info := HeroInfo.new()
var _rarity: Label
var _count: Label
var _back: Button
var _random_button: Button
var _start: Button
var _leaving := false
## The way into the run (tests replace it so no scene changes).
var _enter := func() -> void: _go(RunSession.MAP_SCENE)


func _needs_run() -> bool:
	return false


func _back_scene() -> String:
	return RunSession.DIFFICULTY_SCENE


func _build() -> void:
	_cfg = Content.registry.hub_presentation()
	_hub = AudioHub.get_hub(get_tree())
	_profile = RunSession.get_profile()
	var config := Content.registry.run_config()
	var heroes: Array[CharacterData] = []
	heroes.assign(Content.registry.meta().starting_roster)
	if not AnimationMapStore.developer_mode():  # unfinished heroes stay out of the shop window
		heroes = heroes.filter(RosterGrid.is_finished)
	_size = mini(config.starting_squad_size, heroes.size())
	_slots.resize(_size)
	_root.add_theme_constant_override("separation", _cfg.pick_gap)
	_build_top(config.difficulty(RunSession.pending_difficulty))
	_build_middle(heroes)
	_build_bottom()
	_add_subtitles()
	var hints := KeyHints.new()
	hints.keyboard_text = KEYS
	hints.gamepad_text = PAD
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(hints)
	for id in _profile.last_squad:
		var hero := Content.registry.character(StringName(id))
		var at := _slots.find(null)
		if at >= 0 and heroes.has(hero) and not _slots.has(hero):
			_slots[at] = hero
			_history.append(hero)
	_roster.highlighted.connect(_on_highlighted)
	_roster.chosen.connect(_on_chosen)
	_roster.remove_requested.connect(func(hero: CharacterData) -> void: _remove(_slots.find(hero)))
	_roster.edge_left.connect(_on_edge_left)
	_info.details_opened.connect(func() -> void: UiFx.panel_in(_info.details()))
	_info.details_closed.connect(_sfx.bind(&"ui_back"))
	get_viewport().gui_focus_changed.connect(_keep_details_focus)
	_refresh()
	_roster.focus_hero()


func _build_top(difficulty: RunDifficulty) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _cfg.pick_gap)
	_root.add_child(row)
	_back = _button("Back", _cfg.body_font_size, _cfg.pick_button_size)
	_back.pressed.connect(func() -> void: _go(RunSession.DIFFICULTY_SCENE))
	row.add_child(_back)
	var title := _title("Choose your squad")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", _cfg.message_font_size)
	title.text += " - %s run" % difficulty.display_name
	row.add_child(title)
	_random_button = _button("Random", _cfg.body_font_size, _cfg.pick_button_size)
	_random_button.name = "Random"
	_random_button.pressed.connect(_random)
	row.add_child(_random_button)


func _build_middle(heroes: Array[CharacterData]) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _cfg.pick_gap)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(row)
	var columns := _select.columns
	_roster.custom_minimum_size.x = columns * _select.tile_size.x + (columns - 1) * _select.tile_gap + 2 * _select.grid_padding
	_roster.set_heroes(heroes)
	row.add_child(_roster)
	_view.swaps = true
	_view.closeness = _cfg.pick_view_closeness
	_view.custom_minimum_size = Vector2(_select.view_size.x, 0)
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_view)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", _select.row_gap)
	row.add_child(column)
	_rarity = _label("", _cfg.pick_rarity_font_size)
	_rarity.name = "Rarity"
	column.add_child(_rarity)
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.details_host = _view
	column.add_child(_info)
	_info.details_button().focus_entered.connect(_link)


func _build_bottom() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _cfg.pick_gap)
	_root.add_child(row)
	for i in _size:
		var place := SquadPlace.new()
		place.setup(str(i + 1), true)
		place.name = "Place_%d" % (i + 1)
		place.pressed.connect(_on_place_pressed.bind(i))
		place.right_clicked.connect(_remove.bind(i))
		place.focus_entered.connect(_on_place_focused.bind(i))
		row.add_child(place)
		_places.append(place)
	_count = _label("", _cfg.pick_count_font_size, HORIZONTAL_ALIGNMENT_CENTER)
	_count.theme_type_variation = &"HeadingLabel"
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_count)
	_start = _button("Start run", _cfg.message_font_size, _cfg.pick_start_size)
	_start.name = "Start"
	_start.pressed.connect(_begin)
	row.add_child(_start)


## A picked hero says their battle line; its English words are shown under the model.
func _add_subtitles() -> void:
	var hud := Content.registry.presentation().hud.duplicate() as HudConfig
	hud.subtitle_width = _select.subtitle_width
	hud.subtitle_bottom_hud_hidden = _select.subtitle_bottom
	var strip := SubtitleStrip.new()
	_view.add_child(strip)
	strip.setup(hud, Content.registry.subtitles(), null, _hub)


func _picked() -> Array[String]:
	var ids: Array[String] = []
	for hero in _slots:
		if hero != null:
			ids.append(str(hero.id))
	return ids


func _full() -> bool:
	return not _slots.has(null)


func _on_chosen(hero: CharacterData) -> void:
	if _info.details() != null:
		return
	var at := _slots.find(hero)
	if at >= 0:
		_remove(at)
		return
	var to := _slots.find(null)
	if to < 0:
		_roster.tile(hero.id).shake()
		_sfx(&"ui_error")
		_view.set_note("Squad is full. Take someone out first.")
		return
	_slots[to] = hero
	_history.append(hero)
	_sfx(&"ui_confirm")
	var skin := HeroLooks.chosen(hero)
	var line := StringName(skin.moment_voice_sounds.get(&"battle_start", &"")) if skin != null else &""
	if line != &"":
		_sfx(line)
	_refresh()
	_places[to].pop()
	_roster.tile(hero.id).stamp()
	if _full():
		_start.grab_focus()


func _on_place_pressed(at: int) -> void:
	if _slots[at] != null:
		_remove(at)
	else:
		_to_roster()


func _remove(at: int) -> void:
	if at < 0 or _slots[at] == null:
		return
	_history.erase(_slots[at])
	_slots[at] = null
	_sfx(&"ui_denied")
	_refresh()


func _undo() -> void:
	if not _history.is_empty():
		_remove(_slots.find(_history.back()))


func _random() -> void:
	var pool := _roster.heroes().duplicate()
	pool.shuffle()
	_history.clear()
	for i in _size:
		_slots[i] = pool[i]
		_history.append(pool[i])
		_places[i].pop()
	_sfx(&"ui_confirm")
	_refresh()
	_start.grab_focus()


func _refresh() -> void:
	var target := _slots.find(null)
	var badges := {}
	for i in _places.size():
		_places[i].set_hero(_slots[i])
		_places[i].is_target = i == target
		if _slots[i] != null:
			badges[_slots[i].id] = _places[i].mark
	_roster.set_badges(badges)
	_view.set_note("")
	var count := _picked().size()
	_count.text = "Picked %d of %d" % [count, _size]
	_start.disabled = count != _size
	_start.focus_mode = Control.FOCUS_NONE if _start.disabled else Control.FOCUS_ALL
	_start.theme_type_variation = &"SlantButtonOff" if _start.disabled else &"SlantButtonMain"
	_link()


## Where the direction keys lead from everything that is not a tile (the grid walks itself).
func _link() -> void:
	var hero := _roster.highlighted_hero()
	var tile: Control = _roster.tile(hero.id if hero != null else _roster.heroes()[0].id)
	var details := _info.details_button()
	_neighbors(_back, _back, _random_button, _back, tile)
	_neighbors(_random_button, _back, details, _random_button, tile)
	var after: Control = _places.back() if _start.disabled else _start
	_neighbors(details, tile, details, _random_button, after)
	for i in _places.size():
		var left: Control = _places[i - 1] if i > 0 else _places[i]
		var right: Control = _places[i + 1] if i + 1 < _places.size() else after
		if right == _places[i] and not _start.disabled:
			right = _start
		_neighbors(_places[i], left, right, tile, _places[i])
	_neighbors(_start, _places.back(), _start, details, _start)


func _neighbors(control: Control, left: Control, right: Control, top: Control, bottom: Control) -> void:
	control.focus_neighbor_left = left.get_path()
	control.focus_neighbor_right = right.get_path()
	control.focus_neighbor_top = top.get_path()
	control.focus_neighbor_bottom = bottom.get_path()


func _on_edge_left(side: Side) -> void:
	if side == SIDE_RIGHT:
		_info.details_button().grab_focus()
	elif side == SIDE_BOTTOM:
		if _full():
			_start.grab_focus()
		else:
			_places[_slots.find(null)].grab_focus()
	elif side == SIDE_TOP:
		_random_button.grab_focus()


func _on_highlighted(hero: CharacterData) -> void:
	if _info.details() != null:
		return
	_show(hero)
	_link()


func _on_place_focused(at: int) -> void:
	if _slots[at] != null:
		_show(_slots[at])


func _show(hero: CharacterData) -> void:
	if _shown != null:
		var order := _roster.heroes()
		_view.swap_side = 1.0 if order.find(hero) > order.find(_shown) else -1.0
	_shown = hero
	_view.show_hero(hero)
	_info.show_hero(_run_view(hero))
	var row := Content.registry.run_config().row_for(hero.id)
	var rarity := row.rarity if row != null else 1
	_rarity.text = "%s  Rarity %d" % ["★".repeat(rarity), rarity]
	if not _cfg.pick_rarity_colors.is_empty():
		_rarity.add_theme_color_override("font_color",
				_cfg.pick_rarity_colors[clampi(rarity - 1, 0, _cfg.pick_rarity_colors.size() - 1)])


## The hero as the run plays them: the run's own stats in place of the battle ones.
func _run_view(hero: CharacterData) -> CharacterData:
	if not _run_views.has(hero.id):
		var copy := hero.duplicate() as CharacterData
		var row := Content.registry.run_config().row_for(hero.id)
		if row != null:
			for stat: Array in HeroInfo.STATS:
				copy.set(stat[1], row.get(stat[1]))
		_run_views[hero.id] = copy
	return _run_views[hero.id]


func _to_roster() -> void:
	var last := _roster.highlighted_hero()
	_roster.focus_hero(last.id if last != null else &"")


## A panel on top keeps the focus: the mouse passing over a tile must not take it away.
func _keep_details_focus(control: Control) -> void:
	var details := _info.details()
	if details != null and details.is_inside_tree() and control != details and not details.is_ancestor_of(control):
		details.grab_focus.call_deferred()


## Seen before the focused control, so Tab does not move the focus.
func _input(event: InputEvent) -> void:
	if _leaving:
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
	var from := get_viewport().gui_get_focus_owner()
	if WASD.has(code):
		if from is RosterGrid.Tile:
			_roster.move_focus(WASD[code], (from as RosterGrid.Tile).hero.id)
		elif from != null and from.find_valid_focus_neighbor(WASD[code]) != null:
			from.find_valid_focus_neighbor(WASD[code]).grab_focus()
	elif key != null and key.echo:
		return
	elif code == KEY_BACKSPACE or button == JOY_BUTTON_X:
		_undo()
	elif button == JOY_BUTTON_START:
		if _full():
			_begin()
		else:
			_sfx(&"ui_error")
	elif button == JOY_BUTTON_BACK or event.is_action_pressed(&"ui_focus_next") \
			or event.is_action_pressed(&"ui_focus_prev"):
		if _shown != null:
			_sfx(&"ui_click")
			_info.open_details()
	else:
		return
	get_viewport().set_input_as_handled()


func _sfx(key: StringName) -> void:
	_hub.play_sfx(key)


func _begin() -> void:
	var ids := _picked()
	if _leaving or ids.size() != _size:
		return
	_leaving = true
	_sfx(&"ui_confirm")
	_profile.last_squad = PackedStringArray(ids)
	RunSession.save_profile()
	RunSession.start(RunSession.pending_difficulty, ids)
	_enter.call()
