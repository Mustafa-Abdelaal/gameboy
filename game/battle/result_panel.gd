class_name ResultPanel
extends Control
## The end-of-fight panel (Victory, Defeat) of battle.tscn: the title, the battle's numbers, the hero who
## dealt the most damage and the buttons. Its look, times and button texts come from
## content/presentation/result_screen.tres (ResultScreenConfig), the shared HUD colors from the HudConfig.
## The title and the info lines are written by battle.gd, and it decides what the buttons do.

## Which buttons the panel offers. WON: go on. LOST: retry or quit. ENDLESS: play again, change squad, main
## menu. RUN: go on in the node-map run, or main menu.
enum Choice { WON, LOST, ENDLESS, RUN }

@onready var _dim: ColorRect = $Dim
@onready var _area: Control = $Center
@onready var _panel: PanelContainer = $Center/Panel
@onready var _rows: VBoxContainer = $Center/Panel/VBox
@onready var _title: Label = $Center/Panel/VBox/ResultLabel
@onready var _rule: ColorRect = $Center/Panel/VBox/Rule
@onready var _info: Label = $Center/Panel/VBox/StatsLabel
@onready var _restart: Button = $Center/Panel/VBox/RestartButton
@onready var _squad: Button = $Center/Panel/VBox/ChangeSquadButton
@onready var _menu: Button = $Center/Panel/VBox/MenuButton
var _tween: Tween
## The rows built for the last battle: the numbers and the top hero's card.
var _built: Array[Control] = []
## Label -> the number it counts up to.
var _counts: Dictionary[Label, int] = {}


func _ready() -> void:
	for button: Button in [_restart, _squad, _menu]:
		button.mouse_entered.connect(button.grab_focus)  # one mark: the mouse moves the same one the keys do


static func look() -> ResultScreenConfig:
	return Content.registry.find(&"ResultScreenConfig", &"result_screen") as ResultScreenConfig


## Shows the panel in `accent`. Without `animate` it is there at once (autoplay, captures).
func open(hud: HudConfig, accent: Color, animate: bool, tally: BattleTally, choice: Choice) -> void:
	var cfg := look()
	_reset()
	_style(hud, cfg, accent)
	_build(hud, cfg, accent, tally)
	visible = true
	_offer(cfg, choice)
	if not animate:
		return
	_dim.modulate.a = 0.0
	_area.modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_dim, "modulate:a", 1.0, cfg.in_time)
	_tween.tween_property(_area, "modulate:a", 1.0, cfg.in_time)
	_tween.tween_property(_area, "position:y", 0.0, cfg.in_time).from(cfg.slide) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var delay := 0.0
	for row: Control in _rows.get_children():
		if not row.visible:
			continue
		row.modulate.a = 0.0
		delay += cfg.row_stagger
		_tween.tween_property(row, "modulate:a", 1.0, cfg.in_time).set_delay(delay)
	for label in _counts:
		label.text = grouped(0)
		_tween.tween_method(func(value: float) -> void: label.text = grouped(roundi(value)),
				0.0, float(_counts[label]), cfg.count_time).set_delay(delay) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close() -> void:
	_reset()
	visible = false


## 1234567 as "1,234,567".
static func grouped(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:  # digits in a group  # tune-ok
		out = "," + digits.right(3) + out  # tune-ok
		digits = digits.left(-3)  # tune-ok
	return ("-" if value < 0 else "") + digits + out


func _reset() -> void:
	if _tween != null:
		_tween.kill()
	_dim.modulate.a = 1.0
	_area.modulate.a = 1.0
	_area.offset_top = 0.0
	_area.offset_bottom = 0.0
	_counts.clear()
	for row in _built:
		_rows.remove_child(row)
		row.queue_free()
	_built.clear()
	for row: Control in _rows.get_children():
		row.modulate.a = 1.0


## Shows the buttons of `choice` and marks the first. The up and down keys go round these buttons only.
func _offer(cfg: ResultScreenConfig, choice: Choice) -> void:
	var texts: Dictionary[Button, String] = {}
	match choice:
		Choice.WON:
			texts = {_menu: cfg.continue_text}
		Choice.LOST:
			texts = {_restart: cfg.retry_text, _menu: cfg.quit_text}
		Choice.ENDLESS:
			texts = {_restart: cfg.play_again_text, _squad: cfg.change_squad_text, _menu: cfg.main_menu_text}
		Choice.RUN:
			texts = {_restart: cfg.continue_text, _menu: cfg.main_menu_text}
	for button: Button in [_restart, _squad, _menu]:
		button.visible = texts.has(button)
		button.text = texts.get(button, "")
	var shown: Array[Button] = []
	shown.assign(texts.keys())
	for i in shown.size():
		var button := shown[i]
		var above := shown[i - 1].get_path()  # -1 is the last one
		var below := shown[(i + 1) % shown.size()].get_path()
		button.focus_neighbor_top = above
		button.focus_previous = above
		button.focus_neighbor_bottom = below
		button.focus_next = below
		button.focus_neighbor_left = button.get_path()
		button.focus_neighbor_right = button.get_path()
	shown[0].grab_focus()


func _build(hud: HudConfig, cfg: ResultScreenConfig, accent: Color, tally: BattleTally) -> void:
	_add_number(hud, cfg, cfg.turns_text, tally.turns)
	_add_number(hud, cfg, cfg.damage_text, tally.total_damage)
	var hero := tally.top_hero()
	if hero != null:
		_add_hero(hud, cfg, accent, hero, tally.damage_of(hero))


## Puts a built row above the buttons.
func _add_row(row: Control) -> void:
	_rows.add_child(row)
	_rows.move_child(row, _restart.get_index())
	_built.append(row)


func _add_number(hud: HudConfig, cfg: ResultScreenConfig, text: String, value: int) -> void:
	var band := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = cfg.number_band_color
	box.content_margin_left = cfg.number_band_padding.x
	box.content_margin_right = cfg.number_band_padding.x
	box.content_margin_top = cfg.number_band_padding.y
	box.content_margin_bottom = cfg.number_band_padding.y
	band.add_theme_stylebox_override("panel", box)
	var line := HBoxContainer.new()
	var what := HudKit.label(hud, text, cfg.number_name_font_size, hud.dim_text_color)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(what)
	line.add_child(_number(hud, value, cfg.number_font_size, cfg.number_color))
	band.add_child(line)
	_add_row(band)


func _number(hud: HudConfig, value: int, font_size: int, color: Color) -> Label:
	var label := HudKit.label(hud, grouped(value), font_size, color)
	_counts[label] = value
	return label


func _add_hero(hud: HudConfig, cfg: ResultScreenConfig, accent: Color, hero: Combatant, damage: int) -> void:
	var card := PanelContainer.new()
	card.name = "TopHero"
	card.add_theme_stylebox_override("panel", HudKit.panel_style(hud, cfg.hero_card_color, accent, int(cfg.hero_card_padding)))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", cfg.hero_card_gap)
	line.add_child(_portrait(hud, cfg, hero))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	words.add_child(HudKit.label(hud, cfg.top_hero_text, cfg.hero_caption_font_size, hud.dim_text_color))
	var hero_name := HudKit.label(hud, "", cfg.hero_name_font_size)
	HudKit.fit(hud, hero_name, hero.display_name, cfg.hero_name_font_size,
			cfg.width - cfg.portrait_size - cfg.hero_card_gap - cfg.hero_card_padding * 2.0)  # both sides  # tune-ok
	words.add_child(hero_name)
	words.add_child(_number(hud, damage, cfg.hero_damage_font_size, accent))
	line.add_child(words)
	card.add_child(line)
	_add_row(card)


## The hero's picture, or without one the coloured square with the first letter.
func _portrait(hud: HudConfig, cfg: ResultScreenConfig, hero: Combatant) -> Control:
	var frame := PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.custom_minimum_size = Vector2.ONE * cfg.portrait_size
	var back := HudKit.portrait_color(hero, hud, hud.panel_color)
	frame.add_theme_stylebox_override("panel", HudKit.panel_style(hud, back, hud.dim_text_color, hud.panel_border_width))
	if hero.skin != null and hero.skin.portrait != null:
		var face := TextureRect.new()
		face.texture = hero.skin.portrait
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		frame.add_child(face)
	else:
		var letter := HudKit.label(hud, HudKit.initial(hero), cfg.title_font_size)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		frame.add_child(letter)
	return frame


func _style(hud: HudConfig, cfg: ResultScreenConfig, accent: Color) -> void:
	_dim.color = cfg.dim_color
	_area.set_anchor_and_offset(SIDE_LEFT, cfg.area_left, 0.0)
	var box := HudKit.panel_style(hud, hud.panel_color, accent)
	box.content_margin_left = cfg.padding.x
	box.content_margin_right = cfg.padding.x
	box.content_margin_top = cfg.padding.y
	box.content_margin_bottom = cfg.padding.y
	_panel.add_theme_stylebox_override("panel", box)
	_rows.custom_minimum_size.x = cfg.width
	_rows.add_theme_constant_override("separation", cfg.row_gap)
	_title.add_theme_font_size_override("font_size", cfg.title_font_size)
	_title.add_theme_color_override("font_color", accent)
	_title.add_theme_color_override("font_outline_color", hud.outline_color)
	_title.add_theme_constant_override("outline_size", hud.outline_size)
	_rule.color = accent
	_rule.custom_minimum_size = cfg.rule_size
	_info.add_theme_font_size_override("font_size", cfg.info_font_size)
	_info.add_theme_color_override("font_color", hud.dim_text_color)
	var chosen := HudKit.panel_style(hud, cfg.chosen_fill_color, cfg.chosen_border_color)
	chosen.set_border_width_all(cfg.chosen_border_width)
	chosen.border_width_left = cfg.chosen_bar_width
	for button: Button in [_restart, _squad, _menu]:
		button.custom_minimum_size.y = cfg.button_height
		button.add_theme_font_size_override("font_size", cfg.button_font_size)
		button.add_theme_stylebox_override("focus", chosen)
