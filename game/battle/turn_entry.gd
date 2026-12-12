class_name TurnEntry
extends Control
## One portrait in the turn rail: a rounded square in the unit's skin colour with its initial
## (or its portrait picture), a coloured edge (blue = hero side, red = enemy side) and its
## speed underneath. The unit whose turn it is gets a bigger square, a gold edge and its name.
## The rail moves and resizes entries; this node only draws one.

var unit: Combatant
var token := ""
var is_current := false
var _hud: HudConfig
var _style := StyleBoxFlat.new()
var _initial: Label
var _speed: Label
var _name: Label
## Side length of the square; the rail tweens it when the unit becomes (or stops being) the actor.
var square := 0.0:
	set(v):
		square = v
		custom_minimum_size = Vector2(v, v)
		size = Vector2(v, v)
		pivot_offset = size / 2.0  # tune-ok
		if _initial != null:
			_layout()
		queue_redraw()


func setup(combatant: Combatant, hud: HudConfig, config: BattlePresentationConfig) -> void:
	unit = combatant
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style.bg_color = HudKit.portrait_color(unit, hud, config.turn_strip_fallback_color).darkened(config.turn_strip_darken * 0.5)  # tune-ok
	_style.set_corner_radius_all(hud.panel_radius)
	_style.set_border_width_all(hud.panel_border_width + 1)  # tune-ok
	_style.border_color = hud.rail_party_color if unit.is_party() else hud.rail_enemy_color
	_initial = HudKit.label(hud, HudKit.initial(unit), hud.rail_font_size)
	_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_initial)
	_speed = HudKit.label(hud, str(int(unit.effective_speed())), hud.rail_speed_font_size, hud.dim_text_color)
	add_child(_speed)
	_name = HudKit.label(hud, unit.display_name + (" (back)" if unit.in_back_row else ""), hud.rail_name_font_size)
	_name.visible = false
	add_child(_name)
	modulate.a = hud.rail_back_alpha if unit.in_back_row else 1.0
	_layout()


func set_current(on: bool) -> void:
	is_current = on
	_style.border_color = _hud.card_active_color if on else (_hud.rail_party_color if unit.is_party() else _hud.rail_enemy_color)
	_name.visible = on
	_layout()
	queue_redraw()


func _layout() -> void:
	_initial.size = Vector2(square, square)
	_initial.position = Vector2.ZERO
	_initial.add_theme_font_size_override("font_size", int(_hud.rail_font_size * square / _hud.rail_icon_size))
	_speed.position = Vector2(square - _speed.get_combined_minimum_size().x - 4.0, square - _speed.get_combined_minimum_size().y)  # tune-ok
	_name.position = Vector2(square + 12.0, (square - _name.get_combined_minimum_size().y) / 2.0)  # tune-ok


func _draw() -> void:
	if _hud == null:
		return
	draw_style_box(_style, Rect2(Vector2.ZERO, Vector2(square, square)))
	if unit != null and unit.skin != null and unit.skin.portrait != null:
		draw_texture_rect(unit.skin.portrait, Rect2(Vector2.ONE * 4.0, Vector2(square, square) - Vector2.ONE * 8.0), false)  # tune-ok
