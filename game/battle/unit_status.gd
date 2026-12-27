class_name UnitStatus
extends VBoxContainer
## The tag drawn over one unit: a letter for twins (no name), the white toughness bar (enemies), a slim HP bar with a damage trail
## and status chips. Hero energy is on the hero cards, HP numbers on the target plate, so the tag
## stays small and the 3D scene stays readable. The battle scene moves it to follow the unit and
## feeds it values from played-back events.

var _config: BattlePresentationConfig
var _hud: HudConfig
var chips: StatusChips
## "BROKEN", shown while an enemy's shield layers are gone.
var _layers_label: Label
var _toughness: ToughnessBar
var _boss := false
var _weaknesses: HBoxContainer  # empty and hidden until there is data: it takes no space
var _class_icon: TextureRect  # the same
var _hp_bar: TrailBar
var _hp := 0
var _bare := false  # a hero's bottom card carries name, bars and statuses, so the 3D model stays uncovered
var _max_hp := 1

@onready var _name_label: Label = %NameLabel


func setup(unit: Combatant, config: BattlePresentationConfig) -> void:
	_config = config
	_hud = config.hud
	name = unit.key
	custom_minimum_size.x = _hud.tag_width if unit.is_party() else _hud.enemy_tag_width
	_name_label.visible = false
	_name_label.add_theme_font_size_override("font_size", _hud.tag_name_font_size if unit.is_party() else _hud.enemy_tag_name_font_size)
	_name_label.add_theme_constant_override("outline_size", _hud.tag_outline_size)
	var enemy := not unit.is_party()
	_weaknesses = HBoxContainer.new()
	_weaknesses.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weaknesses.alignment = BoxContainer.ALIGNMENT_CENTER
	_weaknesses.add_theme_constant_override("separation", int(_hud.weakness_gap))
	_weaknesses.visible = false
	add_child(_weaknesses)
	_layers_label = Label.new()
	_layers_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layers_label.add_theme_font_size_override("font_size", config.chip_font_size)
	_layers_label.add_theme_color_override("font_color", config.shield_number_color)
	_layers_label.add_theme_color_override("font_outline_color", _hud.outline_color)
	_layers_label.add_theme_constant_override("outline_size", _hud.tag_outline_size)
	add_child(_layers_label)
	_toughness = ToughnessBar.new()
	_toughness.setup(_hud, _hud.toughness_tag_height)
	add_child(_toughness)
	var bars := HBoxContainer.new()
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bars)
	_class_icon = TextureRect.new()
	_class_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_class_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_class_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_class_icon.custom_minimum_size = Vector2.ONE * _hud.class_icon_size
	_class_icon.visible = false
	bars.add_child(_class_icon)
	var bar_height := _hud.enemy_bar_height if enemy else _hud.tag_bar_height
	_hp_bar = TrailBar.new()
	_hp_bar.setup(_hud, config.enemy_hp_color if enemy else config.party_hp_color, config.bar_background_color, bar_height)
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bars.add_child(_hp_bar)
	_hp_bar.set_value_now(unit.hp, unit.max_hp)
	_hp = unit.hp
	_max_hp = unit.max_hp
	chips = StatusChips.new()
	add_child(chips)
	chips.setup(config, _hud.enemy_status_size, _hud.enemy_status_max)
	set_layers(unit.layers, unit.layers_max)
	_bare = unit.is_party() and not _hud.party_tags_visible
	if _bare:
		_apply_bare()


## The damage types this enemy is weak to, shown as icons above the toughness bar (at most weakness_max).
func set_weaknesses(icons: Array[Texture2D]) -> void:
	for child in _weaknesses.get_children():
		_weaknesses.remove_child(child)
		child.queue_free()
	for icon in icons.slice(0, _hud.weakness_max):
		var picture := TextureRect.new()
		picture.texture = icon
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2.ONE * _hud.weakness_icon_size
		_weaknesses.add_child(picture)
	_weaknesses.visible = not icons.is_empty() and not _layers_label.visible


## The enemy's class, as an icon left of its HP bar; null takes it off.
func set_class_icon(icon: Texture2D) -> void:
	_class_icon.texture = icon
	_class_icon.visible = icon != null


## Back-row heroes show no bars over the model (their card has them),
## which keeps the crowded left side readable.
func set_compact(on: bool) -> void:
	if _bare:
		_apply_bare()
		return
	chips.visible = not on
	_hp_bar.visible = not on
	_name_label.modulate.a = _hud.tag_back_name_alpha if on else 1.0


## "A", "B" for two enemies with one name, the only text over a head; empty shows nothing.
func set_letter(letter: String) -> void:
	_name_label.text = letter
	_name_label.visible = not letter.is_empty() and not _boss and not _bare


func _apply_bare() -> void:
	_name_label.visible = false
	_hp_bar.visible = false
	_layers_label.visible = false
	_toughness.visible = false
	chips.visible = false


## Animates the HP bar to `value` (the HP after the hit or heal); the damage trail follows.
func set_hp(value: int, max_hp: int) -> void:
	_hp = value
	_max_hp = max_hp
	_hp_bar.set_value(float(value), float(max_hp))


func hp_text() -> String:
	return "%d / %d" % [_hp, _max_hp]


## Shows the shield layers left as the toughness bar (nothing for a unit that has none), with BROKEN under it.
func set_layers(left: int, most: int, broken := false) -> void:
	_layers_label.visible = most > 0 and broken
	_toughness.visible = most > 0 and not _boss
	_toughness.set_layers(left, most, broken)
	_weaknesses.visible = _weaknesses.get_child_count() > 0 and not _layers_label.visible
	if broken:
		_layers_label.text = "BROKEN"
		_layers_label.add_theme_color_override("font_color", _config.crit_color)


## Kept for the battle's event playback: hero energy is drawn on the hero card, not here.
func set_energy(_value: int, _max_energy: int) -> void:
	pass


func play_defeat() -> void:
	create_tween().tween_property(self, "modulate:a", 0.0, _config.defeat_duration)


## Hides the whole tag while a cue hides its body. Not `visible` or `modulate`: the stage and the fades own those.
func set_cue_hidden(on: bool) -> void:
	visibility_layer = 0 if on else 1


func is_cue_hidden() -> bool:
	return visibility_layer == 0


## Places the widget so its bottom middle sits on `screen_point`.
func follow(screen_point: Vector2) -> void:
	position = screen_point - Vector2(size.x / 2.0, size.y)  # tune-ok


## The boss's bars are the wide ones at the top of the screen: its tag keeps only the status chips and BROKEN.
func set_boss_mode() -> void:
	_boss = true
	_toughness.visible = false
	_name_label.visible = false
	_hp_bar.visible = false
