class_name ResultPanel
extends Control
## The end-of-fight panel (Victory, Defeat) of battle.tscn: a dark leaning sheet from the right with the title in
## huge letters, the battle's numbers, the hero who dealt the most damage and the buttons, one line after another.
## A win is staged: the word alone in the middle with a streak of light, then it moves to its place while the sheet
## comes in, then the rows, then the buttons. A loss has no streak and no gold: the word fades in, in cool grey.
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
var _lost := false
var _time := INF  # seconds since the panel opened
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
	_word.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.add_child(_word)
	_hints.keyboard_text = "Space  choose"
	_hints.gamepad_text = "A  choose"
	_hints.custom_minimum_size.y = style.options_row_height
	_rows.add_child(_hints)
	_rows.sort_children.connect(_lean_rows)


static func look() -> ResultScreenConfig:
	return Content.registry.find(&"ResultScreenConfig", &"result_screen") as ResultScreenConfig


## Shows the panel in `accent`. Without `animate` it is there at once (autoplay, captures). `heroes` are listed with
## their damage; `lost` is for a node-map fight that was lost (the other losses are known by their `choice`).
func open(hud: HudConfig, accent: Color, animate: bool, tally: BattleTally, choice: Choice,
		heroes: Array[Combatant] = [], lost := false) -> void:
	var cfg := look()
	_reset()
	_lost = lost or choice == Choice.LOST or choice == Choice.ENDLESS
	_accent = UiStyle.get_style().result_defeat_color if _lost else accent
	_style(cfg)
	_build(hud, cfg, tally, heroes)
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
	var count := _rows.get_child_count()
	var rows := (style.result_rows_at_lost if _lost else style.result_rows_at_won) + count * style.result_row_step_won
	var buttons := 0.0 if _lost else style.result_buttons_at + count * style.result_row_step_won
	return maxf(rows + style.result_count_time, buttons + style.result_row_time)


## The whole panel as it is `time` seconds after it opened.
func _show_at(time: float) -> void:
	var style := UiStyle.get_style()
	_time = time
	var opened := clampf(time / style.result_sheet_time, 0.0, 1.0)
	if not _lost:  # the sheet comes in while the word moves to its place on it
		opened = clampf((time - style.result_word_move_at) / style.result_word_move_time, 0.0, 1.0)
	_sheet_in = ease(opened, style.dialog_open_curve)
	_sheet.queue_redraw()
	_dim.modulate.a = opened
	_word.time = INF  # the word comes as a whole
	_word.queue_redraw()
	_place_word(time)
	var at := style.result_rows_at_lost if _lost else style.result_rows_at_won
	var buttons_in := false
	for row: Control in _rows.get_children():
		if not row.visible or row == _title:
			continue
		if not _lost and not buttons_in and (row is Button):
			buttons_in = true
			at = maxf(at, style.result_buttons_at)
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
		at += style.result_row_step_won


## Lost: the word fades in where it belongs. Won: it starts big in the middle of the screen, shrinks, stands, and
## moves to its place.
func _place_word(time: float) -> void:
	var style := UiStyle.get_style()
	_word.position = Vector2.ZERO
	_word.scale = Vector2.ONE
	if _lost:
		_word.modulate.a = clampf(time / style.result_defeat_fade, 0.0, 1.0)
		return
	_word.modulate.a = clampf(time / style.result_word_appear, 0.0, 1.0)
	var moved := smoothstep(0.0, 1.0, (time - style.result_word_move_at) / style.result_word_move_time)
	if moved >= 1.0:
		return
	var wide := _word.word_font.get_string_size(_word.word, HORIZONTAL_ALIGNMENT_LEFT, -1, style.stamp_size).x
	var middle := Vector2(_title.size.x - wide / 2.0, _title.size.y / 2.0)  # of the drawn letters  # tune-ok
	var shrunk := clampf(time / style.result_word_shrink_time, 0.0, 1.0)
	_word.pivot_offset = middle
	_word.scale = Vector2.ONE * lerpf(style.result_word_grow, 1.0, ease(shrunk, style.dialog_open_curve))
	_word.position = (global_position + size / 2.0 - _title.global_position - middle) * (1.0 - moved)  # tune-ok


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
	_word.position = Vector2.ZERO
	_word.scale = Vector2.ONE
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


func _build(hud: HudConfig, cfg: ResultScreenConfig, tally: BattleTally, heroes: Array[Combatant]) -> void:
	for line in _info.text.split("\n", false):
		var parts := line.split(": ", true, 1)
		var value: Label = null
		if parts.size() > 1:
			value = _label(parts[1], cfg.number_font_size, cfg.number_color)
		_add_line(cfg, parts[0], value)
	_add_line(cfg, cfg.turns_text, _number(tally.turns, cfg.number_font_size, cfg.number_color))
	_add_line(cfg, cfg.damage_text, _number(tally.total_damage, cfg.number_font_size, cfg.number_color))
	var best := tally.top_hero()
	var listed := heroes.duplicate()
	if listed.is_empty() and best != null:
		listed = [best]
	# Highest damage first; on a tie the squad's own order.
	listed.sort_custom(func(a: Combatant, b: Combatant) -> bool:
		if tally.damage_of(a) != tally.damage_of(b):
			return tally.damage_of(a) > tally.damage_of(b)
		if a == best or b == best:
			return a == best
		return heroes.find(a) < heroes.find(b))
	for hero: Combatant in listed.slice(0, cfg.hero_rows):
		var share := float(tally.damage_of(hero)) / maxf(tally.damage_of(best), 1.0) if best != null else 0.0
		_add_hero(hud, cfg, hero, tally.damage_of(hero), share, hero == best)


## Puts a built row above the buttons.
func _add_row(row: Control) -> void:
	_rows.add_child(row)
	_rows.move_child(row, _restart.get_index())
	_built.append(row)


## A leaning strip with a name on its left and, when there is one, a value on its right.
func _add_line(cfg: ResultScreenConfig, text: String, value: Label) -> void:
	var style := UiStyle.get_style()
	var row := _strip(cfg.number_band_color, cfg.line_height, style.result_row_padding)
	var line := HFlowContainer.new()  # a value too long to share the line drops under its name
	var what := _label(text, cfg.number_name_font_size, style.text_dim if value != null else cfg.number_color)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(what)
	if value != null:
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(value)
	row.add_child(line)
	_add_row(row)
	if value == null:
		return
	# A value wider than the panel by itself wraps, or it would push the panel and the title off the screen.
	var room := cfg.width - 2.0 * style.result_row_padding  # tune-ok
	var font := value.get_theme_font("font")
	if font.get_string_size(value.text, HORIZONTAL_ALIGNMENT_LEFT, -1, cfg.number_font_size).x > room:
		value.custom_minimum_size.x = room
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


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


## A hero's row: picture, name, damage, and a bar as long as the share of the best one's damage. The best has a
## gold line and says so; a fallen one is grey.
func _add_hero(hud: HudConfig, cfg: ResultScreenConfig, hero: Combatant, damage: int, share: float, best: bool) -> void:
	var style := UiStyle.get_style()
	var fallen := not hero.is_alive()
	var card := _strip(cfg.hero_card_color, cfg.portrait_size, 0.0)
	card.name = "TopHero" if best else "Hero"
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", cfg.hero_card_gap)
	line.add_child(HeroTile.make(hud, hero, cfg.portrait_size, cfg.hero_damage_font_size,
			cfg.fallen_shade if fallen else 0.0))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	if best:
		words.add_child(_label(cfg.top_hero_text, cfg.hero_caption_font_size, style.accent))
	var top := HBoxContainer.new()
	var hero_name := _label("", cfg.hero_name_font_size, style.text_dim if fallen else style.text_main)
	HudKit.fit(hud, hero_name, hero.display_name, cfg.hero_name_font_size, cfg.hero_name_width)
	hero_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_name.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(hero_name)
	top.add_child(_number(damage, cfg.hero_damage_font_size, style.text_dim if fallen else cfg.number_color))
	words.add_child(top)
	var bar := Control.new()
	bar.custom_minimum_size.y = cfg.bar_height
	var fill := cfg.fallen_bar_color if fallen else (style.accent if best else cfg.bar_color)
	bar.draw.connect(func() -> void:
		Slant.fill(bar, Rect2(Vector2.ZERO, bar.size), cfg.bar_back_color)
		if share > 0.0:
			Slant.fill(bar, Rect2(Vector2.ZERO, Vector2(bar.size.x * share, bar.size.y)), fill))
	words.add_child(bar)
	line.add_child(words)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_right", int(style.result_row_padding))
	margin.add_child(line)
	card.add_child(margin)
	if best:
		card.draw.connect(func() -> void:
			Slant.frame(card, Rect2(Vector2.ZERO, card.size), style.accent, cfg.best_line_width))
	_add_row(card)


func _style(cfg: ResultScreenConfig) -> void:
	var style := UiStyle.get_style()
	_dim.color = cfg.dim_color
	_area.anchor_left = 1.0
	_area.offset_left = -cfg.width - style.result_side
	_area.offset_right = -style.result_side
	_rows.custom_minimum_size.x = cfg.width
	_rows.add_theme_constant_override("separation", cfg.row_gap)
	_title.custom_minimum_size.y = cfg.title_height
	_word.word = _title.text.to_upper()
	_word.color = style.result_defeat_color if _lost else Color.WHITE  # tune-ok
	_word.echo = Color(style.result_defeat_echo if _lost else _accent, style.result_echo_alpha)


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
	_draw_streak(style)


## A won battle: a line of light shoots across the screen behind the word.
func _draw_streak(style: UiStyle) -> void:
	if _lost or _time >= style.result_streak_gone:
		return
	var reach := clampf(_time / style.result_streak_run, 0.0, 1.0)
	var left := 1.0 - clampf((_time - style.result_streak_run) / (style.result_streak_gone - style.result_streak_run), 0.0, 1.0)
	_sheet.draw_rect(Rect2(0.0, (_sheet.size.y - style.result_streak_height) / 2.0,  # tune-ok
			_sheet.size.x * reach, style.result_streak_height), Color(Color.WHITE, left))  # tune-ok
