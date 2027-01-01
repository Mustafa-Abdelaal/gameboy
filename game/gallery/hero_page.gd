class_name HeroPage
extends Control
## A hero's page in the Collection (docs/plans/ui-feel.md, U5): the hero stands in the menu place, the four
## parts on the left (Overview, Moves, Looks, Weapon), round portraits at the top, the chosen part at the right,
## without a box. Each part has its own camera view. Numbers: content/ui/collection.tres.

## Another hero is on the page now.
signal hero_changed(hero: CharacterData)

enum Part { OVERVIEW, MOVES, LOOKS, WEAPON }

const PART_NAMES: Array[String] = ["Overview", "Moves", "Looks", "Weapon"]
const WEAPON_LOOKS := "res://content/presentation/weapon_looks.tres"
const GLYPHS := {"Basic": ActionButton.Glyph.BASIC, "Light": ActionButton.Glyph.LIGHT,
		"Heavy": ActionButton.Glyph.HEAVY, "Ultimate": ActionButton.Glyph.SIGNATURE}
const NUMBER := "[+\\-]?\\d+(\\.\\d+)?%?"

var hero: CharacterData
var part := Part.OVERVIEW
var _heroes: Array[CharacterData] = []
var _view: HeroView
var _place: MenuPlace
var _config := CollectionConfig.get_config()
var _team := TeamSelectConfig.get_config()
var _hub: AudioHub
var _quiet := true

var _top := HBoxContainer.new()
var _list := VBoxContainer.new()
var _column := Control.new()
var _content: Control
var _portraits: Array[Portrait] = []
var _parts: Array[PartButton] = []
var _rows: Array[Button] = []  # what can be chosen in the right column (moves or looks)
var _moves: Array[MoveData] = []
var _details: Array[Control] = []
var _move_at := 0
var _play_left := 0.0
var _aim_left := 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Theme.new()
	theme.default_font = _team.font


func _ready() -> void:
	_hub = AudioHub.get_hub(get_tree())
	_top.add_theme_constant_override("separation", _config.portrait_gap)
	_top.alignment = BoxContainer.ALIGNMENT_CENTER
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top.offset_top = _config.portrait_top
	_top.offset_bottom = _config.portrait_top + _config.portrait_side
	_list.add_theme_constant_override("separation", _config.row_gap)
	add_child(_list)
	_list.position = Vector2(_config.side_margin, _config.list_top)
	_list.size.x = _config.list_width
	for i in PART_NAMES.size():
		var button := PartButton.new(PART_NAMES[i])
		_list.add_child(button)
		_parts.append(button)
		button.focus_entered.connect(func() -> void:
			_hover_sound()
			set_part(i))
		button.pressed.connect(func() -> void:
			set_part(i)
			if not _rows.is_empty():
				_rows[_start_row()].grab_focus())
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	_column.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_column.offset_left = -_config.side_margin - _config.column_width
	_column.offset_right = -_config.side_margin
	_column.offset_top = _config.column_top
	_column.offset_bottom = -_config.column_bottom
	_view.model_shown.connect(func(_who: CharacterData) -> void:
		if visible:
			_aim_left = _config.hand_settle_time)


## `view` is the screen's hero view, standing in `place`.
func setup(view: HeroView, place: MenuPlace) -> void:
	_view = view
	_place = place


## Opens on `who`; `heroes` are the ones the portraits show, in order.
func open(heroes: Array[CharacterData], who: CharacterData, at := Part.OVERVIEW) -> void:
	_quiet = true
	visible = true
	_heroes = heroes
	hero = who
	part = at
	_build_portraits()
	_fill_parts()
	_drop_content()
	_build_content()
	_aim_camera()
	_parts[part].grab_focus()
	_come_in([_top, _list], _config.list_delay)
	_come_in([_content], _config.column_delay)
	_quiet = false
	if at == Part.LOOKS and not _rows.is_empty():
		_quiet = true
		_rows[_start_row()].grab_focus()
		_quiet = false


func close() -> void:
	visible = false
	_play_left = 0.0
	_aim_left = 0.0
	_drop_content()
	_view.show_hero(hero)  # a look only tried on comes off
	_place.face(_view.place_index, 0.0, _config.turn_time)


func set_part(to: Part) -> void:
	if to == part:
		return
	if part == Part.LOOKS:
		_view.show_hero(hero)
	part = to
	_fill_parts()
	_change_content(_config.part_out_time, _config.part_out_time, _config.part_in_end - _config.part_out_time)
	_aim_camera()


## The next hero (by 1) or the one before (by -1).
func step_hero(by: int) -> void:
	show_hero(_heroes[posmod(_heroes.find(hero) + by, _heroes.size())])


func show_hero(who: CharacterData) -> void:
	if who == hero:
		return
	var in_column := _content != null and get_viewport().gui_get_focus_owner() != null \
			and _content.is_ancestor_of(get_viewport().gui_get_focus_owner())
	_view.swap_side = 1.0 if _heroes.find(who) > _heroes.find(hero) else -1.0
	hero = who
	_sfx(&"ui_click")
	_view.show_hero(hero)
	_move_at = 0
	_fill_parts()
	_change_content(_config.hero_out_time, _config.hero_in_delay, _config.fade_time)
	_aim_camera()
	for i in _portraits.size():
		_portraits[i].chosen = _heroes[i] == hero
		_portraits[i].queue_redraw()
	if in_column:
		_parts[part].grab_focus()
	hero_changed.emit(hero)


## The buttons of the four parts, the portraits and the rows at the right: for tests and the screen.
func part_buttons() -> Array[PartButton]:
	return _parts


func rows() -> Array[Button]:
	return _rows


func portraits() -> Array[Portrait]:
	return _portraits


func _process(delta: float) -> void:
	if not visible:
		return
	if _play_left > 0.0:
		_play_left -= delta
		if _play_left <= 0.0:
			_play_move()
	if _aim_left > 0.0:
		_aim_left -= delta
		if _aim_left <= 0.0:
			_aim_camera()


func _aim_camera() -> void:
	var at := _view.place_index
	var time := _config.camera_time
	_place.face(at, _config.looks_turn_degrees if part == Part.LOOKS else 0.0, _config.turn_time)
	match part:
		Part.OVERVIEW:
			_place.go_to(&"page", at, time)
		Part.MOVES:
			_place.go_to(&"moves", at, time)
		Part.LOOKS:
			_place.go_to(&"pick", at, time)
		Part.WEAPON:
			# No weapon to show: stay back, a close-up would frame only the hero's body.
			if GalleryLogic.signature_weapon(hero.id) == null:
				_place.go_to(&"page", at, time)
				return
			var bones: Array[StringName] = []
			var skin := HeroLooks.chosen(hero)
			if skin != null and skin.worn().hand_bone != &"":
				bones.append(skin.worn().hand_bone)
			bones.append_array((load(WEAPON_LOOKS) as WeaponLookConfig).fallback_hand_bones)
			_place.go_to_point(&"weapon", _place.bone_point(at, bones, _config.hand_fallback), time)


# --- the left list and the portraits

func _fill_parts() -> void:
	for i in _parts.size():
		_parts[i].set_icon(_part_icon(i))
		_parts[i].chosen = i == part
		_parts[i].refresh()
	_link_parts()


func _part_icon(at: int) -> Control:
	var side := _config.icon_side
	if at == Part.OVERVIEW and not hero.elements.is_empty():
		return AttributeBadge.make(hero.elements[0], side)
	if at == Part.WEAPON and hero.combat_class != &"":
		return AttributeBadge.make(hero.combat_class, side)
	return _glyph(ActionButton.Glyph.SWAP if at == Part.LOOKS else ActionButton.Glyph.LIGHT, null)


func _glyph(glyph: ActionButton.Glyph, texture: Texture2D, locked := false) -> Control:
	var icon := ActionButton.Icon.new()
	icon.setup(Content.registry.presentation().hud, glyph)
	icon.side = _config.icon_side
	icon.custom_minimum_size = Vector2.ONE * _config.icon_side
	icon.locked = locked
	icon.texture = texture
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _build_portraits() -> void:
	for child in _portraits:
		_top.remove_child(child)
		child.queue_free()
	_portraits.clear()
	# all in one row inside the window: the more heroes, the smaller each one (the design width is the narrowest canvas)
	var count := _heroes.size()
	var room: float = float(ProjectSettings.get_setting("display/window/size/viewport_width")) - _config.portrait_clear * 2.0  # tune-ok: both ends
	var side := minf(_config.portrait_side, floorf((room - _config.portrait_gap * (count - 1)) / count))
	for who in _heroes:
		var portrait := Portrait.new(who)
		portrait.custom_minimum_size = Vector2.ONE * side
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # stays round when smaller than the row
		portrait.chosen = who == hero
		_top.add_child(portrait)
		_portraits.append(portrait)
		portrait.pressed.connect(show_hero.bind(who))
		portrait.focus_entered.connect(_hover_sound)
	UiNav.keep_focus_row(_portraits)


## Up and down run through the four parts, up from the first reaches the portraits, right reaches the column.
func _link_parts() -> void:
	var current := _heroes.find(hero)
	for i in _parts.size():
		var button := _parts[i]
		button.focus_neighbor_top = _parts[i - 1].get_path() if i > 0 else _portraits[current].get_path()
		button.focus_neighbor_bottom = _parts[mini(i + 1, _parts.size() - 1)].get_path()
		button.focus_neighbor_left = button.get_path()
		button.focus_neighbor_right = button.get_path()
		if i == part and not _rows.is_empty():
			button.focus_neighbor_right = _rows[_start_row()].get_path()
	for portrait in _portraits:
		portrait.focus_neighbor_bottom = _parts[part].get_path()


func _start_row() -> int:
	if part == Part.LOOKS:
		return clampi(hero.skins.find(HeroLooks.chosen(hero)), 0, _rows.size() - 1)
	return clampi(_move_at, 0, _rows.size() - 1)


# --- the right column

func _drop_content() -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	_content = null
	_rows.clear()


## The old words leave in `out` seconds; the new ones come from `from` on, in `time`.
func _change_content(out: float, from: float, time: float) -> void:
	var old := _content
	if old != null:
		old.process_mode = Node.PROCESS_MODE_DISABLED  # it can be neither pressed nor focused while it leaves
		for button in old.find_children("*", "BaseButton", true, false):
			(button as BaseButton).focus_mode = Control.FOCUS_NONE
			(button as BaseButton).mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tween := old.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_property(old, "modulate:a", 0.0, out)
		tween.tween_callback(old.queue_free)
	_build_content()
	_come_in([_content], from, time)


func _come_in(nodes: Array, delay: float, time := -1.0) -> void:
	for node: Control in nodes:
		var lasts := time if time >= 0.0 else _config.fade_time
		node.modulate.a = 0.0
		node.offset_transform_enabled = true
		node.offset_transform_visual_only = true
		node.offset_transform_position = Vector2(_config.slide, 0.0)
		var tween := node.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(node, "modulate:a", 1.0, lasts).set_delay(delay)
		tween.tween_property(node, "offset_transform_position", Vector2.ZERO, lasts).set_delay(delay)


func _build_content() -> void:
	_rows.clear()
	_moves.clear()
	_details.clear()
	_play_left = 0.0
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_column.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content = scroll
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", _config.row_gap)
	scroll.add_child(box)
	match part:
		Part.OVERVIEW:
			_build_overview(box)
		Part.MOVES:
			_build_moves(box)
		Part.LOOKS:
			_build_looks(box)
		Part.WEAPON:
			_build_weapon(box)
	for i in _rows.size():
		var row := _rows[i]
		row.focus_neighbor_left = _parts[part].get_path()
		row.focus_neighbor_right = row.get_path()
		row.focus_neighbor_top = _rows[i - 1].get_path() if i > 0 else row.get_path()
		row.focus_neighbor_bottom = _rows[mini(i + 1, _rows.size() - 1)].get_path()
	_link_parts()
	if part == Part.MOVES and not _rows.is_empty():
		_open_move(_start_row())


func _build_overview(box: VBoxContainer) -> void:
	box.add_child(name_block(hero))
	if not hero.tags.is_empty():
		var tag_names: Dictionary = Content.registry.balance().tags
		var words := PackedStringArray()
		for tag in hero.tags:
			words.append(tag_names.get(tag, String(tag).capitalize()))
		_say(box, " · ".join(words), _config.small_font_size, UiStyle.get_style().accent)
	_line(box)
	for stat: Array in HeroInfo.STATS:
		_pair(box, stat[0], str(hero.get(stat[1])))
		_line(box)
	_say(box, hero.description, _config.text_font_size, UiStyle.get_style().text_dim)


## A hero who changes during the battle shows both sets under their own heading, and his support move after them
## under a third one.
func _build_moves(box: VBoxContainer) -> void:
	var changer := CharacterPanel.changer_of(hero)
	if changer != null:
		_heading(box, "Before %s" % changer.display_name)
	for slot: Array in HeroInfo.SLOTS:
		if changer != null and slot[1] == &"support_skill":
			continue
		_add_slot(box, slot)
	if changer != null:
		_heading(box, "After %s" % changer.display_name)
	var changed: Array[MoveData] = [hero.changed_basic, hero.changed_light, hero.changed_heavy, hero.changed_ultimate]
	for i in changed.size():
		if changed[i] != null:
			_add_move(box, HeroInfo.SLOTS[i][0], changed[i])
	if changer != null and hero.support_skill != null:
		_heading(box, "Support")
		_add_move(box, "Support", hero.support_skill)


func _add_slot(box: VBoxContainer, slot: Array) -> void:
	var move := hero.get(slot[1]) as MoveData
	if move != null:
		_add_move(box, slot[0], move)
	elif slot[2]:  # tune-ok
		_say(box, HeroInfo.locked_text(hero), _config.text_font_size, UiStyle.get_style().text_dim)
		_line(box)


func _heading(box: Control, text: String) -> void:
	_say(box, text, _config.word_font_size, UiStyle.get_style().text_main)
	_line(box)


func _add_move(box: VBoxContainer, slot: String, move: MoveData) -> void:
	var at := _rows.size()
	var glyph: ActionButton.Glyph = GLYPHS.get(slot, ActionButton.Glyph.SWAP)
	var row := PartButton.new(move.display_name, _config.text_font_size)
	row.set_icon(_glyph(glyph, move.icon))
	row.wrap_word()
	box.add_child(row)
	_rows.append(row)
	_moves.append(move)
	var details := VBoxContainer.new()
	details.visible = false
	details.add_theme_constant_override("separation", _config.row_gap)
	box.add_child(details)
	_details.append(details)
	var costs := HBoxContainer.new()
	costs.add_theme_constant_override("separation", _config.row_gap)
	details.add_child(costs)
	_say(costs, slot, _config.small_font_size, UiStyle.get_style().text_dim, false)
	if move.energy_cost > 0:
		costs.add_child(CostMark.new(true))
		_say(costs, str(move.energy_cost), _config.small_font_size, _config.energy_color, false)
	if move.skill_point_change != 0:
		costs.add_child(CostMark.new(false))
		_say(costs, "%+d" % move.skill_point_change, _config.small_font_size, UiStyle.get_style().accent, false)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.custom_minimum_size.x = _config.move_text_width
	text.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	text.add_theme_font_size_override("normal_font_size", _config.text_font_size)
	text.text = gold_numbers(move.description)
	details.add_child(text)
	_line(box)
	row.focus_entered.connect(func() -> void:
		_hover_sound()
		_open_move(at))
	row.pressed.connect(func() -> void:
		_open_move(at)
		_play_move())


## One move is open at a time: it shows its cost and text, and plays its clip after a short rest.
func _open_move(at: int) -> void:
	_move_at = at
	for i in _rows.size():
		_details[i].visible = i == at
		(_rows[i] as PartButton).chosen = i == at
		(_rows[i] as PartButton).refresh()
	_parts[Part.MOVES].focus_neighbor_right = _rows[at].get_path()
	_play_left = _config.move_play_delay


## The body clip only: no effects, and nobody to hit.
func _play_move() -> void:
	_play_left = 0.0
	if part != Part.MOVES or _move_at >= _moves.size():
		return
	var skin := HeroLooks.chosen(hero)
	if skin == null:
		return
	_place.play_once(_view.place_index, skin.worn(), clip_of(skin.worn(), _moves[_move_at]))


## The clip that shows `move` on `skin`: its own list, else the first one its timeline plays, else the plain one.
static func clip_of(skin: SkinData, move: MoveData) -> StringName:
	var clip := skin.move_clip(move.id, 0)
	if clip != &"":
		return clip
	var timeline := skin.timeline_for(move.id)
	if timeline != null:
		for cue in timeline.cues:
			if cue.kind == &"clip" and cue.name != &"":
				return cue.name
	return skin.anim_ultimate if move.kind == MoveData.Kind.ULTIMATE else skin.anim_attack


static func gold_numbers(text: String) -> String:
	var find := RegEx.create_from_string(NUMBER)
	var colour := UiStyle.get_style().accent.to_html(false)
	return find.sub(text.replace("[", "[lb]"), "[color=#%s]$0[/color]" % colour, true)


func _build_looks(box: VBoxContainer) -> void:
	var worn := HeroLooks.chosen(hero)
	for skin in hero.skins:
		var row := LookPicker.Row.new(hero, skin, skin == worn)
		box.add_child(row)
		_rows.append(row)
		row.focus_entered.connect(func() -> void:
			_hover_sound()
			_view.show_hero(hero, skin)
			_frame(row))
		row.focus_exited.connect(_frame.bind(row))
		row.draw.connect(_draw_frame.bind(row))
		row.pressed.connect(func() -> void:
			HeroLooks.choose(hero, skin)
			_view.show_hero(hero, skin)
			_sfx(&"ui_click")
			for other in _rows:
				(other as LookPicker.Row).words[1].text = "wearing" if other == row else "")
	_say(box, "Same moves and numbers.", _config.small_font_size, UiStyle.get_style().text_dim)


func _frame(row: Button) -> void:
	row.queue_redraw()


func _draw_frame(row: Button) -> void:
	if row.has_focus():
		Slant.frame(row, Rect2(Vector2.ZERO, row.size), UiStyle.get_style().accent, _team.focus_border_width)


func _build_weapon(box: VBoxContainer) -> void:
	var weapon := GalleryLogic.signature_weapon(hero.id)
	if weapon == null:
		_say(box, "No signature weapon yet", _config.word_font_size, UiStyle.get_style().text_dim)
		return
	var style := UiStyle.get_style()
	_say(box, weapon.display_name, _config.word_font_size, style.text_main)
	_say(box, "%s  %s" % [WeaponText.stars(weapon), WeaponText.kind(weapon)],
			_config.small_font_size, style.accent)
	_line(box)
	for stat: Array in [["HP", weapon.max_hp], ["Attack", weapon.attack], ["Defense", weapon.defense],
			["Speed", weapon.speed]]:
		if stat[1] != 0:
			_pair(box, stat[0], "%+d" % stat[1])
			_line(box)
	_say(box, weapon.description, _config.text_font_size, style.text_dim)
	_say(box, WeaponText.effects(weapon), _config.text_font_size, style.text_main)
	var signature := WeaponText.signature(weapon)
	if not signature.is_empty():
		_line(box)
		_say(box, signature, _config.text_font_size, style.accent)
		if weapon.signature_move != null:
			_say(box, weapon.signature_move.display_name, _config.text_font_size, style.text_main)
			_say(box, weapon.signature_move.description, _config.text_font_size, style.text_dim)


# --- small pieces

## The hero's name, and under it class, combat type and elements. Also the shelf's right side.
static func name_block(who: CharacterData) -> VBoxContainer:
	var config := CollectionConfig.get_config()
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", config.row_gap)
	var title := Label.new()
	title.text = who.display_name
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", config.name_font_size)
	box.add_child(title)
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", config.row_gap)
	box.add_child(line)
	var icons := AttributeIcons.get_icons()
	var ids: Array[StringName] = [who.combat_class, who.combat_type]
	ids.append_array(who.elements)
	for id in ids:
		if id == &"":
			continue
		var pair := HBoxContainer.new()
		pair.add_child(AttributeBadge.make(id, TeamSelectConfig.get_config().element_side))
		var word := Label.new()
		word.text = icons.name_of(id)
		word.add_theme_font_size_override("font_size", config.small_font_size)
		word.add_theme_color_override("font_color", UiStyle.get_style().text_dim)
		pair.add_child(word)
		line.add_child(pair)
	return box


func _say(box: Control, text: String, size_px: int, color: Color, wraps := true) -> void:
	if text.is_empty():
		return
	var label := Label.new()
	label.text = text
	if wraps:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	box.add_child(label)


func _pair(box: Control, what: String, value: String) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	_say(row, what, _config.text_font_size, UiStyle.get_style().text_dim, false)
	(row.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_say(row, value, _config.text_font_size, UiStyle.get_style().text_main, false)


func _line(box: Control) -> void:
	var line := ColorRect.new()
	line.color = _config.line_color
	line.custom_minimum_size.y = _config.line_width
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)


func _sfx(key: StringName) -> void:
	_hub.play_sfx(key)


func _hover_sound() -> void:
	if not _quiet:
		_sfx(&"ui_hover")


## An icon and a word, no box. The chosen one is gold with a thin gold line under it.
class PartButton extends Button:
	var chosen := false
	var _config := CollectionConfig.get_config()
	var _holder := CenterContainer.new()
	var _word := Label.new()

	func _init(text_shown: String, size_px := 0) -> void:
		custom_minimum_size.y = _config.row_height
		set_meta("no_fx", true)
		for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		var line := HBoxContainer.new()
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.add_theme_constant_override("separation", _config.row_gap)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
		_holder.custom_minimum_size.x = _config.icon_side
		_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(_holder)
		_word.text = text_shown
		_word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_word.clip_text = true
		_word.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_word.add_theme_font_size_override("font_size", size_px if size_px > 0 else _config.word_font_size)
		line.add_child(_word)
		UiFx.focus_on_hover(self)
		UiFx.press_on(self)
		focus_entered.connect(refresh)
		focus_exited.connect(refresh)

	func word() -> String:
		return _word.text

	## A long name goes onto a second line instead of being cut off, and the row grows to hold it.
	func wrap_word() -> void:
		_word.clip_text = false
		_word.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_word.minimum_size_changed.connect(func() -> void:
			custom_minimum_size.y = maxf(_config.row_height, _word.get_combined_minimum_size().y))

	func set_icon(icon: Control) -> void:
		for child in _holder.get_children():
			_holder.remove_child(child)
			child.queue_free()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_holder.add_child(icon)

	func refresh() -> void:
		var style := UiStyle.get_style()
		_word.add_theme_color_override("font_color",
				style.accent if chosen else (style.text_main if has_focus() else style.text_dim))
		queue_redraw()

	func _draw() -> void:
		var style := UiStyle.get_style()
		if chosen:
			draw_rect(Rect2(0.0, size.y - _config.line_width, size.x, _config.line_width), style.accent)
		if has_focus() and not chosen:
			draw_rect(Rect2(0.0, size.y - _config.line_width, size.x, _config.line_width), style.text_main)


## A small round face; the hero on the page wears a gold ring.
class Portrait extends Button:
	var hero: CharacterData
	var chosen := false
	var _config := CollectionConfig.get_config()

	func _init(who: CharacterData) -> void:
		hero = who
		tooltip_text = who.display_name
		custom_minimum_size = Vector2.ONE * _config.portrait_side
		set_meta("no_fx", true)
		for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		UiFx.focus_on_hover(self)
		UiFx.press_on(self)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		var style := UiStyle.get_style()
		var middle := size / 2.0  # tune-ok
		var radius := size.x / 2.0  # tune-ok
		var back := TeamSelectConfig.get_config().panel_color
		if not hero.elements.is_empty():
			back = back.lerp(AttributeIcons.get_icons().colour_of(hero.elements[0]),
					TeamSelectConfig.get_config().tile_tint)
		back.a = 1.0
		draw_circle(middle, radius, back)
		var picture := CharacterIcon.texture_for(hero)
		if picture != null:
			var whole := Vector2(picture.get_size())
			var face := CharacterIcon.face_for(hero)
			if not face.has_area():
				face = Rect2(Vector2.ZERO, Vector2.ONE)
			var side := maxf(face.size.x * whole.x, face.size.y * whole.y)
			var centre := face.get_center() * whole
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for i in _config.portrait_points:
				var out := Vector2.from_angle(TAU * i / _config.portrait_points)
				points.append(middle + out * radius)
				uvs.append((centre + out * side / 2.0) / whole)  # tune-ok
			draw_colored_polygon(points, Color.WHITE, uvs, picture)
		else:
			var font := TeamSelectConfig.get_config().font
			var size_px := _config.text_font_size
			draw_string(font, Vector2(0.0, middle.y + font.get_ascent(size_px) / 2.0),  # tune-ok
					hero.display_name.left(1), HORIZONTAL_ALIGNMENT_CENTER, size.x, size_px, style.text_main)
		var ring := style.accent if chosen else (style.text_main if has_focus() else _config.line_color)
		draw_arc(middle, radius, 0.0, TAU, _config.portrait_points, ring,
				_config.portrait_ring if chosen or has_focus() else _config.line_width, true)


## What a move costs: a diamond for skill points, a ring for energy.
class CostMark extends Control:
	var energy: bool
	var _config := CollectionConfig.get_config()

	func _init(of_energy: bool) -> void:
		energy = of_energy
		custom_minimum_size = Vector2.ONE * _config.cost_side
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var middle := size / 2.0  # tune-ok
		var radius := _config.cost_side / 2.0  # tune-ok
		if energy:
			draw_arc(middle, radius * 0.8, 0.0, TAU, _config.portrait_points, _config.energy_color,  # tune-ok
					_config.portrait_ring, true)
			draw_circle(middle, radius * 0.3, _config.energy_color)  # tune-ok
			return
		draw_colored_polygon(PackedVector2Array([middle + Vector2(0, -radius), middle + Vector2(radius, 0),
				middle + Vector2(0, radius), middle + Vector2(-radius, 0)]), UiStyle.get_style().accent)
