class_name HubCard
extends Button
## A clickable card for the hub: a character icon, its name, its rank pips and extra lines of text.
## Used for the bench slots and the shop offers. An empty card (no character) shows only a caption.
## Look only; the screen decides what a click does.

var _selected := false
var _lean := false  # icon cards lean; text-heavy ones stay upright so the words fit
var _cfg: HubPresentationConfig
var _fill: Color
var _selected_fill: Color


## `lines` are extra text rows under the name (price, owned copies, reasons). rank 0 = no pips.
static func make(config: HubPresentationConfig, size: Vector2, character: CharacterData, rank: int, lines: Array = [], max_rank := 0) -> HubCard:
	var card := HubCard.new()
	card._cfg = config
	card.set_meta("no_fx", true)  # its border answers instead of a straight accent bar
	card.custom_minimum_size = size
	card.focus_mode = Control.FOCUS_NONE
	card._lean = true
	card._fill = config.card_color if character != null else config.card_empty_color
	card._selected_fill = config.card_selected_color
	card._paint()
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)  # tune-ok: look only
	card.add_child(box)
	if character != null:
		var icon := CharacterIcon.make(character, config.icon_size)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(icon)
		box.add_child(_text(character.display_name, config.card_font_size, Color.WHITE))
		if rank > 0:
			box.add_child(_text(pips(rank, max_rank), config.card_font_size, config.gold_color))
	for line in lines:
		box.add_child(_text(line, config.card_small_font_size, Color(1, 1, 1, 0.85)))
	return card


## A card with only text: a title line and small lines under it (weapons, hero rows). Lines may be
## plain strings or [text, color] pairs.
static func make_text(config: HubPresentationConfig, size: Vector2, title: String, lines: Array = [], title_color := Color.WHITE, top_align := false) -> HubCard:
	var card := HubCard.new()
	card._cfg = config
	card.set_meta("no_fx", true)  # its border answers instead of a straight accent bar
	card.custom_minimum_size = size
	card.focus_mode = Control.FOCUS_NONE
	card._fill = config.card_color
	card._selected_fill = config.card_selected_color
	card._paint()
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_BEGIN if top_align else BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)  # tune-ok: look only
	card.add_child(box)
	box.offset_left = 8  # tune-ok: look only, text wraps inside the card edge
	box.offset_right = -8  # tune-ok: look only
	if top_align:
		box.offset_top = 8  # tune-ok: look only
	box.add_child(_text(title, config.card_font_size, title_color))
	for line in lines:
		var text: String = line if line is String else line[0]
		var color: Color = Color(1, 1, 1, 0.85) if line is String else line[1]
		box.add_child(_text(text, config.card_small_font_size, color))
	return card


## "●●○○" style rank pips: `rank` filled, up to `max_rank` in total (no empty ones when max_rank is 0).
static func pips(rank: int, max_rank := 0) -> String:
	return "●".repeat(rank) + "○".repeat(maxi(max_rank - rank, 0))


static func _text(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func set_selected(on: bool) -> void:
	_selected = on
	_paint()


func _paint() -> void:
	var normal := _box(_selected_fill if _selected else _fill, 4 if _selected else 1, UiStyle.get_style().accent if _selected else Color(1, 1, 1, 0.2))  # tune-ok: look only
	var hover := _box((_selected_fill if _selected else _fill).lightened(0.12), 3, UiStyle.get_style().accent)  # tune-ok: look only
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", hover)
	add_theme_stylebox_override("disabled", _box(_fill.darkened(0.2), 1, Color(1, 1, 1, 0.1)))  # tune-ok: look only
	var focus := _box(Color.TRANSPARENT, 5, Color.WHITE)  # tune-ok: the keyboard and gamepad highlight, drawn on top
	focus.draw_center = false
	add_theme_stylebox_override("focus", focus)


func _box(color: Color, border: int, border_color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.skew = Vector2(UiStyle.get_style().slant if _lean else 0.0, 0.0)
	sb.set_border_width_all(border)
	sb.border_color = border_color
	return sb
