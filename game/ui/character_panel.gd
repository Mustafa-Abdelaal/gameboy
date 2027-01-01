class_name CharacterPanel
extends PanelContainer
## Info panel for one character: portrait, name, element, description, stats in leaning boxes, then a row per move
## (picture, slot and hits, name, cost, text). show_weapon() lays out a weapon the same way. Everything is read from
## the content; sizes and colours: TeamSelectConfig and UiStyle. Used by the Details panel and the characters page.

const EMPTY_TEXT := "Hover or click a hero to see their stats and moves."
const GLYPHS := {"Basic": ActionButton.Glyph.BASIC, "Light": ActionButton.Glyph.LIGHT, "Heavy": ActionButton.Glyph.HEAVY,
		"Ultimate": ActionButton.Glyph.SIGNATURE, "Signature": ActionButton.Glyph.SIGNATURE}

var _config := TeamSelectConfig.get_config()
var _hero: CharacterData
var _more := Control.new()  # fades the last lines while there is more to scroll to

@onready var _scroll: ScrollContainer = $Margin/Scroll
@onready var _header: HBoxContainer = %Header
@onready var _icon_holder: Control = %IconHolder
@onready var _name: Label = %NameLabel
@onready var _badges: HFlowContainer = %Badges
@onready var _description: Label = %DescriptionLabel
@onready var _stats: HBoxContainer = %Stats
@onready var _moves: VBoxContainer = %Moves
@onready var _empty: Label = %EmptyLabel


func _ready() -> void:
	theme = Theme.new()
	theme.default_font = _config.font
	_empty.text = EMPTY_TEXT
	_name.add_theme_font_size_override("font_size", _config.heading_font_size)
	_style(_description, _config.name_font_size, UiStyle.get_style().text_main)
	_badges.add_theme_constant_override("h_separation", _config.padding)
	_stats.add_theme_constant_override("separation", _config.row_gap)
	_moves.add_theme_constant_override("separation", _config.row_gap)
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more.draw.connect(_draw_more)
	add_child(_more)
	var bar := _scroll.get_v_scroll_bar()
	bar.changed.connect(_more.queue_redraw)
	bar.value_changed.connect(func(_at: float) -> void: _more.queue_redraw())
	show_hero(null)


## Shows `hero`, or the empty hint when null.
func show_hero(hero: CharacterData) -> void:
	_clear(hero != null)
	_hero = hero
	if hero == null:
		return
	_icon_holder.add_child(CharacterIcon.make(hero, _config.kit_portrait_side))
	_icon_holder.custom_minimum_size = Vector2.ONE * _config.kit_portrait_side
	_icon_holder.visible = true
	_name.text = hero.display_name
	_description.text = hero.description
	for element in hero.elements:
		_add_badge(element)
	for stat: Array in [["HP", hero.max_hp], ["Attack", hero.attack], ["Defense", hero.defense],
			["Speed", hero.speed], ["Energy", hero.max_energy]]:
		_add_stat(stat[0], str(stat[1]))
	_add_move_sets(hero)
	_add_row(_symbol("Back row", null), "Back row", HeroInfo.BACK_ROW_DETAILS, "", [])
	if hero.support_skill != null:
		_add_move("Support", hero.support_skill, SupportText.describe(hero.support_skill))
	var weapon := GalleryLogic.signature_weapon(hero.id)
	if weapon != null:
		_add_heading("Signature weapon: %s" % weapon.display_name)
		_add_move("Signature", weapon.signature_move)


## Shows a weapon: name, rarity, class, base stats, normal effect, signature owner and move.
func show_weapon(weapon: WeaponData) -> void:
	_clear(weapon != null)
	_hero = null
	if weapon == null:
		return
	_icon_holder.visible = false
	_name.text = weapon.display_name
	_description.text = weapon.description
	var stars := Label.new()
	stars.text = WeaponText.stars(weapon)
	_style(stars, _config.body_font_size, UiStyle.get_style().accent)
	_badges.add_child(stars)
	_add_badge(weapon.weapon_class, "Kind: %s" % WeaponText.kind(weapon))
	for stat: Array in [["HP", weapon.max_hp], ["Attack", weapon.attack], ["Defense", weapon.defense], ["Speed", weapon.speed]]:
		if stat[1] != 0:
			_add_stat(stat[0], "%+d" % stat[1])
	_stats.visible = _stats.get_child_count() > 0
	_add_heading("Normal effect (%s-class heroes only)" % WeaponText.group_label(weapon.weapon_class))
	_add_text(_moves, WeaponText.effects(weapon), _config.name_font_size, UiStyle.get_style().text_main)
	var sig := WeaponText.signature(weapon)
	if not sig.is_empty():
		_add_heading(sig)
		_add_move("Signature", weapon.signature_move)


func _clear(filled: bool) -> void:
	for part: Control in [_header, _stats, _moves]:
		part.visible = filled
	_empty.visible = not filled
	for holder: Control in [_icon_holder, _badges, _stats, _moves]:
		for child in holder.get_children():
			holder.remove_child(child)
			child.queue_free()


## The move that changes `hero` for the rest of the battle ("Trace On"), null for a hero who never changes.
static func changer_of(hero: CharacterData) -> MoveData:
	var found: MoveData = null
	for move: MoveData in [hero.basic, hero.light, hero.heavy, hero.ultimate]:
		if move != null and move.effects.any(func(e: EffectData) -> bool: return e is TransformEffect):
			found = move
	return found


## A hero who changes during the battle shows both sets, headed by the move that does it.
func _add_move_sets(hero: CharacterData) -> void:
	var slots := ["Basic", "Light", "Heavy", "Ultimate"]
	var moves: Array[MoveData] = [hero.basic, hero.light, hero.heavy, hero.ultimate]
	var changer := changer_of(hero)
	if changer == null:
		for i in slots.size():
			_add_move(slots[i], moves[i])
		return
	var changed: Array[MoveData] = [hero.changed_basic, hero.changed_light, hero.changed_heavy, hero.changed_ultimate]
	_add_heading("Before %s" % changer.display_name)
	for i in slots.size():
		if moves[i] == null:
			_add_row(_symbol(slots[i], null), slots[i], "Locked", "", [])
		else:
			_add_move(slots[i], moves[i])
	_add_heading("After %s" % changer.display_name)
	for i in slots.size():
		_add_move(slots[i], changed[i])


func _add_move(slot: String, move: MoveData, more := "") -> void:
	if move == null:
		return
	var caption := slot
	var hits := move.hit_count()
	if hits > 0:
		caption += " · %d hit%s" % [hits, "" if hits == 1 else "s"]
	_add_row(_symbol(slot, move), caption, move.display_name, HeroInfo.cost_text(move), [move.description, more])


## One move: its picture, then slot and name with the cost at the right, then its text.
func _add_row(symbol: Control, caption: String, title: String, cost: String, texts: Array[String]) -> void:
	var style := UiStyle.get_style()
	var card := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = style.strip_color
	back.set_content_margin_all(_config.row_gap)
	card.add_theme_stylebox_override("panel", back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _config.padding)
	card.add_child(row)
	symbol.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(symbol)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", _config.row_gap)
	words.add_child(top)
	_add_text(top, caption, _config.name_font_size, style.text_dim)
	var price := Label.new()
	price.text = cost
	_style(price, _config.caption_font_size, style.text_main)
	top.add_child(price)
	_add_text(words, title, _config.body_font_size, style.text_main)
	for text in texts:
		if not text.is_empty():
			_add_text(words, text, _config.name_font_size, style.text_dim)
	_moves.add_child(card)


## The move's own picture, else the same drawn symbol as its battle button. An ultimate without a picture shows
## the hero's element, a support skill their class, a slot without a move a padlock.
func _symbol(slot: String, move: MoveData) -> Control:
	var side := _config.kit_icon_side
	if move != null and move.icon == null and _hero != null:
		if slot == "Ultimate" and not _hero.elements.is_empty():
			return AttributeBadge.make(_hero.elements[0], side)
		if slot == "Support" and _hero.combat_class != &"":
			return AttributeBadge.make(_hero.combat_class, side)
	var icon := ActionButton.Icon.new()
	icon.setup(Content.registry.presentation().hud, GLYPHS.get(slot, ActionButton.Glyph.SWAP))
	icon.side = side
	icon.custom_minimum_size = Vector2.ONE * side
	icon.locked = move == null
	icon.texture = move.icon if move != null else null
	return icon


func _add_badge(id: StringName, text := "") -> void:
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", _config.row_gap)
	pair.add_child(AttributeBadge.make(id, _config.element_side))
	var label := Label.new()
	label.text = text if not text.is_empty() else AttributeIcons.get_icons().name_of(id)
	_style(label, _config.name_font_size, UiStyle.get_style().text_dim)
	pair.add_child(label)
	_badges.add_child(pair)


func _add_stat(caption: String, value: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _config.slant_box(_config.panel_border, _config.panel_border_width))
	card.custom_minimum_size.y = _config.stat_box_height
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inside := VBoxContainer.new()
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(inside)
	for part: Array in [[caption, _config.name_font_size, UiStyle.get_style().text_dim],
			[value, _config.body_font_size, UiStyle.get_style().text_main]]:
		var label := Label.new()
		label.text = part[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style(label, part[1], part[2])
		inside.add_child(label)
	_stats.add_child(card)


func _add_heading(text: String) -> void:
	_add_text(_moves, text, _config.body_font_size, UiStyle.get_style().accent)


func _add_text(into: Control, text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style(label, font_size, color)
	into.add_child(label)


func _draw_more() -> void:
	var bar := _scroll.get_v_scroll_bar()
	if not bar.visible or bar.value + bar.page >= bar.max_value - 1.0:  # tune-ok: at the end
		return
	var solid := Color(_config.panel_color, 1.0)
	var clear := Color(solid, 0.0)
	var bottom := _more.size.y - ($Margin as MarginContainer).get_theme_constant("margin_bottom")
	var right := _more.size.x - bar.size.x
	var top := bottom - _config.kit_more_fade
	_more.draw_polygon(PackedVector2Array([Vector2(0.0, top), Vector2(right, top), Vector2(right, bottom), Vector2(0.0, bottom)]),
			[clear, clear, solid, solid])


func _style(label: Label, font_size: int, color: Color) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
