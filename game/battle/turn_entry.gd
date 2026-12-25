class_name TurnEntry
extends Control
## One chip in the turn rail: a small portrait (the unit's skin colour with its initial, or its
## portrait picture), the unit's name and its action value (how much waiting is left until it acts, 0 = now), on
## the shared HUD panel. The edge is blue for
## the hero side and red for the enemy side; the unit whose turn it is gets a taller chip and a gold
## edge. The rail moves and resizes entries; this node only draws one.

var unit: Combatant
var token := ""
var is_current := false
## Portrait only (no name or action value), so the chip stays clear of the field on enemy turns.
var compact := false:
	set(v):
		compact = v
		if _hud != null:
			square = square  # resizes and lays out again
var _hud: HudConfig
var _style := StyleBoxFlat.new()
var _portrait_style := StyleBoxFlat.new()
var _initial: Label
var _wait: Label
var _name: Label
## Height of the chip; the rail tweens it when the unit becomes (or stops being) the actor.
var square := 0.0:
	set(v):
		square = v
		if _hud == null:
			return
		custom_minimum_size = Vector2(chip_width(), v)
		size = custom_minimum_size
		pivot_offset = size / 2.0  # tune-ok
		if _initial != null:
			_layout()
		queue_redraw()


func chip_width() -> float:
	return square if compact else _hud.rail_chip_width


func setup(combatant: Combatant, hud: HudConfig, config: BattlePresentationConfig) -> void:
	unit = combatant
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style = HudKit.panel_style(hud, hud.panel_color, _edge_color(), 0)
	_portrait_style.bg_color = HudKit.portrait_color(unit, hud, config.turn_strip_fallback_color).darkened(config.turn_strip_darken * 0.5)  # tune-ok
	_portrait_style.corner_radius_top_left = hud.panel_cut_small
	_portrait_style.corner_radius_bottom_right = hud.panel_cut_small
	_portrait_style.corner_detail = 1
	_initial = HudKit.label(hud, HudKit.initial(unit), hud.rail_font_size)
	_initial.visible = unit.skin == null or unit.skin.portrait == null  # a picture replaces the letter
	_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_initial)
	_wait = HudKit.label(hud, "", hud.rail_wait_font_size)
	_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_wait)
	_name = HudKit.label(hud, "", hud.rail_name_font_size)
	add_child(_name)
	modulate.a = hud.rail_back_alpha if unit.in_back_row else 1.0
	_layout()


func _edge_color() -> Color:
	if is_current:
		return _hud.card_active_color
	return _hud.rail_party_color if unit.is_party() else _hud.rail_enemy_color


func set_current(on: bool) -> void:
	is_current = on
	_style.border_color = _edge_color()
	_layout()
	queue_redraw()


## The action value, rounded for reading. The rail gives a new one whenever the order is shown again.
func set_wait(value: float) -> void:
	_wait.text = str(roundi(value))
	_layout()


func _layout() -> void:
	var pad := 4.0  # tune-ok
	var face := square - pad * 2.0  # tune-ok
	_wait.visible = not compact
	_name.visible = not compact
	_initial.size = Vector2(face, face)
	_initial.position = Vector2(pad, pad)
	_initial.add_theme_font_size_override("font_size", int(_hud.rail_font_size * face / (_hud.rail_icon_size - pad * 2.0)))  # tune-ok
	if compact:
		return
	var wait_size := Vector2(_hud.rail_wait_width, _wait.get_combined_minimum_size().y)
	_wait.size = wait_size
	_wait.position = Vector2(_hud.rail_chip_width - wait_size.x - 10.0, (square - wait_size.y) / 2.0)  # tune-ok
	var name_x := square + 6.0  # tune-ok
	var label := unit.display_name + (" (back)" if unit.in_back_row else "")
	var room := _wait.position.x - name_x - 4.0  # tune-ok
	HudKit.fit(_hud, _name, label, _hud.rail_name_font_size, room)
	_name.custom_minimum_size.x = room
	_name.size.x = room
	_name.position = Vector2(name_x, (square - _name.get_combined_minimum_size().y) / 2.0)  # tune-ok


func _draw() -> void:
	if _hud == null:
		return
	draw_style_box(_style, Rect2(Vector2.ZERO, Vector2(chip_width(), square)))
	var pad := 4.0  # tune-ok
	var face := Rect2(Vector2.ONE * pad, Vector2.ONE * (square - pad * 2.0))  # tune-ok
	draw_style_box(_portrait_style, face)
	if unit != null and unit.skin != null and unit.skin.portrait != null:
		draw_texture_rect(unit.skin.portrait, face.grow(-2.0), false)  # tune-ok
