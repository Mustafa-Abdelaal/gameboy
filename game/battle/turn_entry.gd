class_name TurnEntry
extends Control
## One chip in the turn rail, like Honkai: Star Rail: the face (the skin's portrait, or its colour with
## the initial) and the action value (how much waiting is left until it acts, 0 = now). No name. A strip
## on the left edge is blue for the hero side and red for the enemy side; the unit whose turn it is gets
## a bigger chip and a gold frame. Two enemies with one name carry a letter on the face. The rail moves
## and resizes entries; this node only draws one.

var unit: Combatant
var token := ""
var is_current := false
var is_ult := false  # the extra entry of an ultimate: a mark where the action value stands
var _hud: HudConfig
var _style := StyleBoxFlat.new()
var _portrait_style := StyleBoxFlat.new()
var _initial: Label
var _wait: Label
var _letter: Label
## Width and height of the chip; the rail tweens it when the unit becomes (or stops being) the actor.
var box_size := Vector2.ZERO:
	set(v):
		box_size = v
		if _hud == null:
			return
		custom_minimum_size = v
		size = v
		pivot_offset = v / 2.0  # tune-ok
		if _initial != null:
			_layout()
		queue_redraw()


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
	_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wait.add_to_group(CompactHud.HIDE_GROUP)
	add_child(_wait)
	# A child of its own, so it is drawn over the portrait (which this node draws itself).
	_letter = HudKit.label(hud, "", hud.rail_letter_font_size, hud.card_active_color)
	_letter.visible = false
	add_child(_letter)
	modulate.a = hud.rail_back_alpha if unit.in_back_row else 1.0
	_layout()


func _edge_color() -> Color:
	return _hud.card_active_color if is_current or is_ult else _hud.panel_border_color


func mark_ultimate() -> void:
	is_ult = true
	_wait.remove_from_group(CompactHud.HIDE_GROUP)  # the mark stays on a small screen
	_wait.modulate.a = 1.0
	_wait.text = _hud.rail_ult_text
	_wait.add_theme_color_override("font_color", _hud.card_active_color)
	_style.border_color = _edge_color()
	_layout()


func set_current(on: bool) -> void:
	is_current = on
	_style.border_color = _edge_color()
	queue_redraw()


## The action value, rounded for reading. The rail gives a new one whenever the order is shown again.
func set_wait(value: float) -> void:
	_wait.text = str(roundi(value))
	_layout()


## "A", "B" for two enemies with one name; empty for everybody else.
func set_letter(letter: String) -> void:
	_letter.text = letter
	_letter.visible = not letter.is_empty()
	_layout()


func _face() -> Rect2:
	var side := box_size.y - _hud.rail_face_pad * 2.0  # tune-ok
	return Rect2(Vector2(_hud.rail_strip_width + _hud.rail_face_pad, _hud.rail_face_pad), Vector2(side, side))


func _layout() -> void:
	var face := _face()
	_initial.size = face.size
	_initial.position = face.position
	var wait_height := _wait.get_combined_minimum_size().y
	_wait.size = Vector2(box_size.x - face.end.x, wait_height)
	_wait.position = Vector2(face.end.x, (box_size.y - wait_height) / 2.0)  # tune-ok
	_letter.position = face.end - _letter.get_combined_minimum_size()


func _draw() -> void:
	if _hud == null:
		return
	draw_style_box(_style, Rect2(Vector2.ZERO, box_size))
	var side_color := _hud.rail_party_color if unit.is_party() else _hud.rail_enemy_color
	draw_rect(Rect2(0.0, 0.0, _hud.rail_strip_width, box_size.y), side_color)  # tune-ok
	if is_current:
		draw_rect(Rect2(Vector2.ZERO, box_size), _hud.card_active_color, false, _hud.panel_border_width * 2.0)  # tune-ok
	var face := _face()
	draw_style_box(_portrait_style, face)
	if unit != null and unit.skin != null and unit.skin.portrait != null:
		draw_texture_rect(unit.skin.portrait, face.grow(-2.0), false)  # tune-ok
