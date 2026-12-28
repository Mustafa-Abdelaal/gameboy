class_name ResultPanel
extends Control
## The end-of-fight panel (Victory, Defeat) of battle.tscn: a dark leaning sheet from the right with the title in
## huge letters, the battle's numbers, the hero who dealt the most damage and the buttons, one line after another.
## The first press while they come in shows the finished panel, the next one answers. Texts and row sizes come from
## content/presentation/result_screen.tres (ResultScreenConfig), times and the sheet from UiStyle (`result_*`).
## The title and the info lines are written by battle.gd, and it decides what the buttons do.

## Which buttons the panel offers. WON and ENDLESS: play again, change squad, main menu. LOST: the same with
## Retry. RUN: go on in the node-map run, or main menu.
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
var _sheet := Control.new()  # the dark leaning shape behind the rows
var _sheet_in := 1.0
var _word := StampWord.new()
var _highlight := UiHighlight.new()
var _hints := KeyHints.new()
var _accent := Color.WHITE  # tune-ok
## The rows built for the last battle: the numbers and the top hero's card.
var _built: Array[Control] = []
## Label -> the number it counts up to.
var _counts: Dictionary[Label, int] = {}


func _ready() -> void:
	var style := UiStyle.get_style()
	var buttons: Array[Button] = [_restart, _squad, _menu]
	for button in buttons:
		button.mouse_entered.connect(button.grab_focus)  # one mark: the mouse moves the same one the keys do
		button.theme_type_variation = &"MenuEntry"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = style.pause_row_height
		for box: String in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(box, StyleBoxEmpty.new())
	UiTheme.apply(self, false)
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)
	move_child(_sheet, _area.get_index())
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_panel.add_child(_highlight)
	_panel.move_child(_highlight, 0)
	_highlight.track(buttons)
	_rule.visible = false
	_info.visible = false  # its lines are shown as rows
	# The letters are drawn by the stamped word, which may run out of the row. clip_text would cut the word too.
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_CHAR
	_title.self_modulate.a = 0.0
	_title.custom_minimum_size.y = style.result_title_height
	_word.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.add_child(_word)
	_hints.keyboard_text = "Space  choose"
	_hints.gamepad_text = "A  choose"
	_hints.add_theme_font_size_override("font_size", style.row_text_size)
	_hints.add_theme_color_override("font_color", style.text_dim)
	_hints.custom_minimum_size.y = style.options_row_height
	_hints.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_rows.add_child(_hints)
	_rows.sort_children.connect(_lean_rows)


static func look() -> ResultScreenConfig:
	return Content.registry.find(&"ResultScreenConfig", &"result_screen") as ResultScreenConfig


## Shows the panel in `accent`. Without `animate` it is there at once (autoplay, captures).
func open(hud: HudConfig, accent: Color, animate: bool, tally: BattleTally, choice: Choice) -> void:
	var cfg := look()
	_reset()
	_accent = accent
	_style(cfg, choice)
	_build(hud, cfg, tally)
	visible = true
	_make_room_for_subtitle(_cover())
	_offer(cfg, choice)
	if not animate:
		_show_at(INF)
		return
	var length := _length()
	_show_at(0.0)
	_tween = create_tween()
	_tween.tween_method(_show_at, 0.0, length, length)
	_tween.tween_callback(_show_at.bind(INF))


## While the lines come in, the first press shows the finished panel; it chooses nothing.
func _input(event: InputEvent) -> void:
	if not visible or _tween == null or not _tween.is_running():
		return
	if event is InputEventMouseMotion or event is InputEventJoypadMotion or event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_F9:
		return  # the content reload of a battle
	_tween.kill()
	_show_at(INF)
	get_viewport().set_input_as_handled()


func _length() -> float:
	var style := UiStyle.get_style()
	return style.result_rows_at + _rows.get_child_count() * style.result_row_step + style.result_count_time


## The whole panel as it is `time` seconds after it opened.
func _show_at(time: float) -> void:
	var style := UiStyle.get_style()
	var opened := clampf(time / style.result_sheet_time, 0.0, 1.0)
	_sheet_in = ease(opened, style.dialog_open_curve)
	_sheet.queue_redraw()
	_dim.modulate.a = opened
	_word.time = time
	_word.queue_redraw()
	var at := style.result_rows_at
	for row: Control in _rows.get_children():
		if not row.visible or row == _title:
			continue
		var shown := clampf((time - at) / style.result_row_time, 0.0, 1.0)
		row.modulate.a = shown
		row.offset_transform_enabled = true
		row.offset_transform_visual_only = true
		row.offset_transform_position.x = style.result_row_slide * (1.0 - ease(shown, style.dialog_open_curve))
		if row == _restart:
			_highlight.modulate.a = shown
		for label in _counts:
			if row.is_ancestor_of(label):
				var counted := clampf((time - at) / style.result_count_time, 0.0, 1.0)
				label.text = grouped(roundi(_counts[label] * ease(counted, style.dialog_open_curve)))
		at += style.result_row_step


func close() -> void:
	_reset()
	_make_room_for_subtitle(0.0)
	visible = false


## How much of the window's right side the sheet covers at the window's foot, where it reaches furthest left.
func _cover() -> float:
	var style := UiStyle.get_style()
	return look().width + style.result_side + style.result_lead + style.result_edge_width + style.slant * size.y / 2.0  # tune-ok


## A hero may still be speaking (the line after a won battle): the subtitle moves into the part the sheet leaves free.
func _make_room_for_subtitle(cover: float) -> void:
	var subtitles := get_parent().get_node_or_null("Subtitles") as Control
	if subtitles != null:
		subtitles.offset_right = -cover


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
	_counts.clear()
	for row in _built:
		_rows.remove_child(row)
		row.queue_free()
	_built.clear()


## Shows the buttons of `choice` and marks the first. The up and down keys go round these buttons only.
func _offer(cfg: ResultScreenConfig, choice: Choice) -> void:
	var texts: Dictionary[Button, String] = {}
	match choice:
		Choice.LOST:
			texts = {_restart: cfg.retry_text, _squad: cfg.change_squad_text, _menu: cfg.main_menu_text}
		Choice.WON, Choice.ENDLESS:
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


func _build(hud: HudConfig, cfg: ResultScreenConfig, tally: BattleTally) -> void:
	for line in _info.text.split("\n", false):
		var parts := line.split(": ", true, 1)
		var value: Label = null
		if parts.size() > 1:
			value = _label(parts[1], cfg.number_font_size, cfg.number_color)
		_add_line(cfg, parts[0], value)
	_add_line(cfg, cfg.turns_text, _number(tally.turns, cfg.number_font_size, cfg.number_color))
	_add_line(cfg, cfg.damage_text, _number(tally.total_damage, cfg.number_font_size, cfg.number_color))
	var hero := tally.top_hero()
	if hero != null:
		_add_hero(hud, cfg, hero, tally.damage_of(hero))


## Puts a built row above the buttons.
func _add_row(row: Control) -> void:
	_rows.add_child(row)
	_rows.move_child(row, _restart.get_index())
	_built.append(row)


## A leaning strip with a name on its left and, when there is one, a value on its right.
func _add_line(cfg: ResultScreenConfig, text: String, value: Label) -> void:
	var style := UiStyle.get_style()
	var row := _strip(cfg.number_band_color, style.result_row_height, style.result_row_padding)
	var line := HBoxContainer.new()
	var what := _label(text, cfg.number_name_font_size, style.text_dim if value != null else cfg.number_color)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(what)
	if value != null:
		line.add_child(value)
	row.add_child(line)
	_add_row(row)


func _strip(color: Color, height: float, padding: float) -> PanelContainer:
	var row := PanelContainer.new()
	var box := StyleBoxEmpty.new()
	box.content_margin_left = padding
	box.content_margin_right = padding
	row.add_theme_stylebox_override("panel", box)
	row.custom_minimum_size.y = height
	row.draw.connect(func() -> void: Slant.fill(row, Rect2(Vector2.ZERO, row.size), color))
	return row


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _number(value: int, font_size: int, color: Color) -> Label:
	var label := _label(grouped(value), font_size, color)
	_counts[label] = value
	return label


func _add_hero(hud: HudConfig, cfg: ResultScreenConfig, hero: Combatant, damage: int) -> void:
	var style := UiStyle.get_style()
	var card := _strip(cfg.hero_card_color, style.result_hero_height, 0.0)
	card.name = "TopHero"
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", cfg.hero_card_gap)
	line.add_child(_portrait(hud, cfg, hero))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	words.add_child(_label(cfg.top_hero_text, cfg.hero_caption_font_size, style.text_dim))
	var hero_name := _label("", cfg.hero_name_font_size, style.text_main)
	HudKit.fit(hud, hero_name, hero.display_name, cfg.hero_name_font_size,
			cfg.width - cfg.portrait_size - cfg.hero_card_gap - style.result_row_padding)
	words.add_child(hero_name)
	words.add_child(_number(damage, cfg.hero_damage_font_size, cfg.number_color))
	line.add_child(words)
	card.add_child(line)
	_add_row(card)


## The hero's picture on a leaning tile, or without one the colour with the first letter.
func _portrait(hud: HudConfig, cfg: ResultScreenConfig, hero: Combatant) -> Control:
	var tile := Control.new()
	tile.custom_minimum_size.x = cfg.portrait_size
	var back := HudKit.portrait_color(hero, hud, hud.panel_color)
	var picture: Texture2D = hero.skin.portrait if hero.skin != null else null
	tile.draw.connect(func() -> void:
		var box := Rect2(Vector2.ZERO, tile.size)
		Slant.fill(tile, box, back)
		if picture != null:
			Slant.picture(tile, box, picture))
	if picture == null:
		var letter := _label(HudKit.initial(hero), cfg.hero_damage_font_size, cfg.number_color)
		letter.set_anchors_preset(Control.PRESET_FULL_RECT)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tile.add_child(letter)
	return tile


func _style(cfg: ResultScreenConfig, choice: Choice) -> void:
	var style := UiStyle.get_style()
	_dim.color = cfg.dim_color
	_area.anchor_left = 1.0
	_area.offset_left = -cfg.width - style.result_side
	_area.offset_right = -style.result_side
	_rows.custom_minimum_size.x = cfg.width
	_rows.add_theme_constant_override("separation", cfg.row_gap)
	_word.word = _title.text.to_upper()
	var bad := choice == Choice.LOST
	_word.color = style.text_main.lerp(_accent, 0.35) if bad else Color.WHITE  # tune-ok
	_word.echo = Color(_accent, 0.75)  # tune-ok


## Every row stands on the sheet's slant: the higher, the further right.
func _lean_rows() -> void:
	for row: Control in _rows.get_children():
		row.position.x = UiStyle.get_style().slant * (_rows.size.y / 2.0 - row.position.y - row.size.y / 2.0)  # tune-ok


func _draw_sheet() -> void:
	var style := UiStyle.get_style()
	var tall := _sheet.size.y
	var left := _area.position.x - style.result_lead + style.result_sheet_slide * (1.0 - _sheet_in)
	var wide := _sheet.size.x - left + style.slant * tall  # its right side stays outside the window
	Slant.fill(_sheet, Rect2(left, 0.0, wide, tall), Color(style.dialog_side_color, style.dialog_side_color.a * _sheet_in))
	Slant.fill(_sheet, Rect2(left - style.result_edge_width, 0.0, style.result_edge_width, tall), Color(_accent, _sheet_in))
