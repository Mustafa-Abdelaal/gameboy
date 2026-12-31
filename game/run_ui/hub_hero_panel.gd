class_name HubHeroPanel
extends PanelContainer
## The hub's panel about one owned hero: face, rank, how close it is to merging, health and attack,
## its weapon, and one line per move. Move names and cost words are HeroInfo's. Look only.

var _state: RunState
var _cfg: HubPresentationConfig
var _box := VBoxContainer.new()
var _strip: StyleBoxFlat


func setup(run: RunState, config: HubPresentationConfig) -> void:
	_state = run
	_cfg = config
	name = "HeroPanel"
	custom_minimum_size.x = config.panel_width
	theme_type_variation = &"RunStrip"
	_box.add_theme_constant_override("separation", 4)  # tune-ok: look only
	add_child(_box)
	_strip = get_theme_stylebox("panel").duplicate()
	_strip.skew.x = config.panel_slant
	add_theme_stylebox_override("panel", _strip)
	resized.connect(_fit_slant)


## The strip leans by slant x height; the shape is drawn inside this panel's own rect, and the text
## inside the part of the shape that every height shares.
func _fit_slant() -> void:
	var lean := _cfg.panel_slant * size.y / 2.0
	_strip.expand_margin_left = -lean
	_strip.expand_margin_right = -lean
	var margin := _strip.border_width_left + _cfg.panel_pad + lean * 2.0
	_strip.content_margin_left = margin
	_strip.content_margin_right = margin


## `picked` is the hero in the player's hand (null = none); the panel says when it shows another.
func show_hero(hero: OwnedHero, picked: OwnedHero = null) -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	if hero == null:
		return
	var who := hero.data
	var dim := UiStyle.get_style().text_dim
	if picked != null:
		# One line, never wrapped: a wrapping label would make the panel taller, its slant wider and it wrap again.
		var state_line := _trimmed("Picked up" if picked == hero else "Looking only. %s is picked up" % picked.data.display_name, _cfg.panel_font_size)
		state_line.name = "PickState"
		state_line.add_theme_color_override("font_color", _cfg.tile_selected_color)
		_box.add_child(state_line)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)  # tune-ok: look only
	_box.add_child(head)
	head.add_child(CharacterIcon.make(who, _cfg.panel_face_size))
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	names.add_child(_trimmed(who.display_name, _cfg.body_font_size))
	names.add_child(_text(HubCard.pips(hero.rank, _state.config.max_rank), _cfg.panel_font_size, _cfg.gold_color))
	if HubBoardView.can_merge(_state, hero):
		names.add_child(_text("One more copy merges it", _cfg.panel_font_size, _cfg.tile_valid_color))
	var fighter := _state.make_combatant(hero, 0, Board.Zone.FRONT)
	_box.add_child(_text("Health %d    Attack %d" % [fighter.max_hp, fighter.attack], _cfg.panel_font_size))
	if hero.weapon != null:
		var data := hero.weapon.data
		var row := HBoxContainer.new()
		row.add_child(WeaponGlyph.make(data.picture_id(), _cfg.tag_icon_size))
		row.add_child(_trimmed("%s %s" % [data.display_name.replace(" (placeholder)", ""), HubCard.pips(hero.weapon.rank, _state.config.weapon_max_rank)], _cfg.panel_font_size))
		_box.add_child(row)
		var stats := _trimmed(WeaponText.stats(data, hero.weapon.rank, _state), _cfg.panel_font_size)
		stats.add_theme_color_override("font_color", dim)
		_box.add_child(stats)
	else:
		_box.add_child(_text("No weapon", _cfg.panel_font_size, dim))
	_box.add_child(HSeparator.new())
	for slot: Array in HeroInfo.SLOTS:
		var move := who.get(slot[1]) as MoveData
		if move == null and not slot[2]:
			continue
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)  # tune-ok: look only
		_box.add_child(line)
		line.add_child(_trimmed(move.display_name.replace(" (placeholder)", "") if move != null else HeroInfo.locked_text(who), _cfg.panel_font_size))
		line.add_child(_text(HeroInfo.cost_text(move) if move != null else "", _cfg.panel_font_size, dim))


func _text(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## A text that takes the room left in its line and is shortened with dots rather than widen the panel.
func _trimmed(text: String, size: int) -> Label:
	var l := _text(text, size)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l
