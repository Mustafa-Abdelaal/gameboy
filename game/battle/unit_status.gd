class_name UnitStatus
extends VBoxContainer
## The name, HP bar and (for heroes) energy bar drawn over one unit. The
## battle scene moves it to follow the unit and feeds it values from events.

var _config: BattlePresentationConfig
var _hp_tween: Tween
var chips: StatusChips
## Shield layers of an enemy ("Layers 2/3", "BROKEN"). Hidden for units without layers.
var _layers_label: Label

@onready var _name_label: Label = %NameLabel
@onready var _hp_bar: ProgressBar = %HpBar
@onready var _hp_label: Label = %HpLabel
@onready var _energy_bar: ProgressBar = %EnergyBar
@onready var _energy_label: Label = %EnergyLabel


func setup(unit: Combatant, config: BattlePresentationConfig) -> void:
	_config = config
	name = unit.key
	chips = StatusChips.new()
	add_child(chips)
	chips.setup(config)
	_name_label.text = unit.display_name
	_style_bar(_hp_bar, config.party_hp_color if unit.is_party() else config.enemy_hp_color)
	_style_bar(_energy_bar, config.energy_color)
	_hp_bar.max_value = unit.max_hp
	_hp_bar.value = unit.hp
	_hp_label.text = "%d / %d" % [unit.hp, unit.max_hp]
	_energy_bar.visible = unit.max_energy > 0
	set_energy(unit.energy, unit.max_energy)
	_layers_label = Label.new()
	_layers_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layers_label.add_theme_font_size_override("font_size", config.chip_font_size)
	_layers_label.add_theme_color_override("font_color", config.shield_number_color)
	add_child(_layers_label)
	move_child(_layers_label, _hp_label.get_index() + 1)
	set_layers(unit.layers, unit.layers_max)


## Back-row heroes show only their name over the model (their card has the bars),
## which keeps the crowded left side readable.
func set_compact(on: bool) -> void:
	chips.visible = not on
	_hp_bar.visible = not on
	_hp_label.visible = not on
	_energy_bar.visible = not on and _energy_bar.max_value > 0
	_energy_label.visible = not on and _energy_bar.max_value > 0


## Animates the HP bar to `value` (the HP after the hit or heal).
func set_hp(value: int, max_hp: int) -> void:
	_hp_label.text = "%d / %d" % [value, max_hp]
	if _hp_tween != null:
		_hp_tween.kill()
	_hp_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hp_tween.tween_property(_hp_bar, "value", float(value), _config.hp_bar_duration)


## Shows the shield layers left (nothing for a unit that has none) or BROKEN.
func set_layers(left: int, most: int, broken := false) -> void:
	_layers_label.visible = most > 0
	if broken:
		_layers_label.text = "BROKEN"
		_layers_label.add_theme_color_override("font_color", _config.crit_color)
	else:
		_layers_label.text = "Layers %d/%d" % [left, most]
		_layers_label.add_theme_color_override("font_color", _config.shield_number_color)


func set_energy(value: int, max_energy: int) -> void:
	_energy_bar.max_value = max_energy
	_energy_bar.value = value
	_energy_label.text = "Energy %d / %d" % [value, max_energy]


func play_defeat() -> void:
	create_tween().tween_property(self, "modulate:a", 0.0, _config.defeat_duration)


## Places the widget so its bottom middle sits on `screen_point`.
func follow(screen_point: Vector2) -> void:
	position = screen_point - Vector2(size.x / 2.0, size.y)  # tune-ok


func _style_bar(bar: ProgressBar, fill_color: Color) -> void:
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	var background := StyleBoxFlat.new()
	background.bg_color = _config.bar_background_color
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", background)


## The boss's bar is the wide one at the top of the screen: its tag keeps only the status chips.
func set_boss_mode() -> void:
	_name_label.visible = false
	_hp_bar.visible = false
	_hp_label.visible = false
	_energy_bar.visible = false
	_energy_label.visible = false
