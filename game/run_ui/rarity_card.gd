class_name RarityCard
extends Button
## The base of the shop and weapon cards: a button with a frame in the rarity colour, that the mouse,
## keys and gamepad all highlight. Its content is added by the screen. Also the small coin a price
## stands in, and a way to put the highlight back after a window rebuilt itself. Look only.

var _cfg: HubPresentationConfig
var _frame := Color.WHITE
var _chosen := false


## `rarity` 1..3 picks the frame colour; 0 gives a plain frame.
static func make_frame(config: HubPresentationConfig, size: Vector2, rarity: int) -> RarityCard:
	var card := RarityCard.new()
	card.setup_frame(config, size, rarity)
	return card


func setup_frame(config: HubPresentationConfig, card_size: Vector2, rarity: int) -> void:
	_cfg = config
	_frame = colour_of(config, rarity)
	set_meta("no_fx", true)  # its border answers instead of a straight accent bar
	custom_minimum_size = card_size
	focus_mode = Control.FOCUS_ALL
	set_meta("ui_fx", true)  # a card answers itself: the theme must not decorate it again
	UiFx.press_on(self)
	UiFx.focus_on_hover(self)
	_paint()


static func colour_of(config: HubPresentationConfig, rarity: int) -> Color:
	if rarity <= 0 or config.rarity_colors.is_empty():
		return Color(1, 1, 1, 0.25)  # tune-ok: look only
	return config.rarity_colors[mini(rarity, config.rarity_colors.size()) - 1]


func set_chosen(on: bool) -> void:
	_chosen = on
	_paint()


func _paint() -> void:
	var fill := _cfg.card_selected_color if _chosen else _cfg.card_color.lerp(_frame, _cfg.rarity_tint)
	add_theme_stylebox_override("normal", _box(fill, 3, _frame))  # tune-ok: look only
	add_theme_stylebox_override("hover", _box(fill.lightened(0.1), 3, _frame.lightened(0.3)))  # tune-ok: look only
	add_theme_stylebox_override("pressed", _box(fill.lightened(0.1), 3, _frame))  # tune-ok: look only
	add_theme_stylebox_override("disabled", _box(fill.darkened(0.35), 2, _frame.darkened(0.45)))  # tune-ok: look only
	var focus := _box(Color.TRANSPARENT, 5, Color.WHITE)  # tune-ok: the keyboard and gamepad highlight
	focus.draw_center = false
	focus.set_expand_margin_all(5)  # tune-ok: it stands around the rarity frame
	add_theme_stylebox_override("focus", focus)


func _box(color: Color, border: int, border_color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_border_width_all(border)
	sb.border_color = border_color
	sb.set_corner_radius_all(_cfg.card_corner_radius)
	return sb


## A column filling a card, inside its frame, that lets clicks through.
static func column(card: Control, separation := 2) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 6  # tune-ok: inside the frame
	box.offset_top = 6  # tune-ok
	box.offset_right = -6  # tune-ok
	box.offset_bottom = -6  # tune-ok
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", separation)
	card.add_child(box)
	return box


static func line(value: String, size: int, color := Color.WHITE, wrap := true) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## The price as a gold coin with the number on it.
static func coin(config: HubPresentationConfig, price: int) -> Control:
	var badge := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = config.gold_color
	sb.border_color = config.gold_color.darkened(0.4)  # tune-ok: the coin's rim
	sb.set_border_width_all(4)  # tune-ok
	sb.set_corner_radius_all(int(config.coin_size))
	badge.add_theme_stylebox_override("panel", sb)
	badge.custom_minimum_size = Vector2.ONE * config.coin_size
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var number := line(str(price), config.body_font_size, Color(0.16, 0.11, 0.02), false)  # tune-ok: dark on gold
	number.clip_text = false
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(number)
	return badge


## Highlights the first of `names` under `root` that exists and can be pressed, else the first that
## exists. Used when a window opens and after it rebuilt itself.
static func focus_first(root: Node, names: Array) -> void:
	var fallback: Control = null
	for wanted in names:
		if str(wanted).is_empty():  # nothing to keep the highlight on; find_child rejects an empty name
			continue
		var found := root.find_child(str(wanted), true, false) as Control
		if found == null or not found.is_inside_tree():
			continue
		if not (found is BaseButton and (found as BaseButton).disabled):
			found.grab_focus()
			return
		if fallback == null:
			fallback = found
	if fallback != null:
		fallback.grab_focus()
