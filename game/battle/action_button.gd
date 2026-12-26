class_name ActionButton
extends Button
## One large action button in the bottom-right bar: a drawn icon, the move name, its skill-point
## cost as diamonds (blue = spends, green = gives), the hit count and a hotkey badge. It is
## greyed when the squad cannot pay, gold when selected, and shows the move text in a tooltip.
## The battle gives it a move with show_move(); the bar pops it in when a turn starts.

enum Glyph { BASIC, LIGHT, HEAVY, SIGNATURE, SWAP }

## A locked button was clicked (the hero has no move in this slot yet).
signal locked_pressed

var skill: MoveData
var locked := false
var _hud: HudConfig
var _glyph: Glyph
var _title: String
var _icon: Icon
var _name: Label
var _detail: Label
var _cost: CostDots
var _badge: Label
var _unaffordable := false
var _pop_tween: Tween


func setup(hud: HudConfig, glyph: Glyph, title: String, hotkey: String) -> void:
	_hud = hud
	_glyph = glyph
	_title = title
	custom_minimum_size = hud.action_size
	focus_mode = Control.FOCUS_NONE
	toggle_mode = true
	clip_text = false
	set_meta("no_fx", true)  # this button animates itself
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(_side_inset() if side in ["left", "right"] else hud.action_padding * 2.0))  # tune-ok
	add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)  # tune-ok
	margin.add_child(column)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 8)  # tune-ok
	column.add_child(top)
	_icon = Icon.new()
	_icon.setup(hud, glyph)
	top.add_child(_icon)
	_cost = CostDots.new()
	_cost.setup(hud)
	_cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cost.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.add_child(_cost)
	_name = HudKit.label(hud, title, hud.action_font_size)
	column.add_child(_name)
	_detail = HudKit.label(hud, "", hud.action_small_font_size, hud.dim_text_color)
	_detail.clip_text = true
	column.add_child(_detail)
	_badge = HudKit.label(hud, hotkey, hud.hotkey_font_size, hud.key_cap_text_color)
	_badge.add_theme_constant_override("outline_size", 0)
	var cap := HudKit.panel_style(hud, hud.key_cap_color, hud.key_cap_color, 0, hud.panel_cut_small)
	cap.content_margin_left = hud.key_cap_padding.x
	cap.content_margin_right = hud.key_cap_padding.x
	cap.content_margin_top = hud.key_cap_padding.y
	cap.content_margin_bottom = hud.key_cap_padding.y
	_badge.add_theme_stylebox_override("normal", cap)
	_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_badge.offset_left = -(_badge.get_combined_minimum_size().x + _side_inset())
	_badge.offset_top = 4.0  # tune-ok
	_badge.offset_right = -_side_inset()
	_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_badge)
	_apply_styles()
	resized.connect(func() -> void: pivot_offset = size / 2.0)  # tune-ok


## Fills the button with `move` (null = this slot is not used by the hero).
func show_move(move: MoveData, kind_name: String, usable: bool, selected: bool, skill_points: int, is_locked := false) -> void:
	skill = move
	_set_locked(is_locked)
	_unaffordable = move != null and not usable
	_icon.texture = move.icon if move != null else null
	_icon.queue_redraw()
	disabled = move == null or not usable
	set_pressed_no_signal(selected)
	if move == null:
		_fit_name("Locked" if locked else kind_name)
		_detail.text = kind_name if locked else ""
		_cost.set_cost(0, false, 0)
		_cost.visible = not locked
		tooltip_text = ""
		return
	var tag := " (placeholder)"
	var move_name := move.display_name.replace(tag, "")
	_fit_name(move.short_name if move.short_name != "" else move_name)
	var parts := PackedStringArray()
	parts.append(kind_name)
	if move.hit_count() > 0:
		parts.append("%d hit%s" % [move.hit_count(), "" if move.hit_count() == 1 else "s"])
	if move.display_name.ends_with(tag):
		parts.append("placeholder")
	_detail.text = " | ".join(parts)
	_cost.set_cost(move.skill_point_change, _unaffordable, skill_points)
	tooltip_text = move.description if move.description != "" else move_name


func _set_locked(on: bool) -> void:
	locked = on
	_icon.locked = on
	_cost.visible = true


## A disabled button emits no `pressed`, so a click on a locked one is caught here.
func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if locked and click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		locked_pressed.emit()


## One-line move name, shrunk to the button's inner width (never wrapped or cut mid-word).
func _fit_name(text: String) -> void:
	HudKit.fit(_hud, _name, text, _hud.action_font_size, _hud.action_size.x - _side_inset() * 2.0)  # tune-ok


## The Swap button: no move, only an on/off look.
func show_swap(enabled: bool, selected: bool) -> void:
	skill = null
	_set_locked(false)
	_unaffordable = false
	disabled = not enabled
	set_pressed_no_signal(selected)
	_fit_name(_title)
	_detail.text = "Back-row hero"
	_cost.set_cost(0, false, 0)
	tooltip_text = "Swap places with a back-row hero."


## Pop-in when the turn starts: grows from a smaller size with a small bounce and fades in.
func pop_in(delay: float) -> void:
	if _pop_tween != null:
		_pop_tween.kill()  # a second pop-in must not fight the first one
	scale = Vector2.ONE * _hud.action_pop_scale
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	_pop_tween = tween
	tween.tween_property(self, "scale", Vector2.ONE, _hud.action_pop_time).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, _hud.action_pop_time * 0.6).set_delay(delay)  # tune-ok


## The button's box is drawn by _draw() (its own shape per action), so the theme boxes are empty.
func _apply_styles() -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


## How far the contents stay from the left and right edges, so they never cross the outline.
func _side_inset() -> float:
	var own := _hud.action_padding * 2.0  # tune-ok
	match _glyph:
		Glyph.LIGHT:
			return _hud.action_slant * 0.5 + _hud.action_padding * 1.5  # tune-ok
		Glyph.HEAVY:
			return own + _hud.action_heavy_line_width
		Glyph.SIGNATURE:
			return _hud.action_point + _hud.action_padding
	return own


## The outline of this action's shape, pulled `inset` pixels inside the button.
func outline_points(inset := 0.0) -> PackedVector2Array:
	var r := Rect2(Vector2.ZERO, size).grow(-inset)
	var l := r.position.x
	var t := r.position.y
	var x := r.end.x
	var y := r.end.y
	match _glyph:
		Glyph.BASIC:
			var c := float(_hud.panel_cut)
			return PackedVector2Array([Vector2(l + c, t), Vector2(x, t), Vector2(x, y - c), Vector2(x - c, y), Vector2(l, y), Vector2(l, t + c)])
		Glyph.LIGHT:
			var s := _hud.action_slant
			return PackedVector2Array([Vector2(l + s, t), Vector2(x, t), Vector2(x - s, y), Vector2(l, y)])
		Glyph.HEAVY:
			var k := _hud.action_heavy_cut
			return PackedVector2Array([Vector2(l + k, t), Vector2(x - k, t), Vector2(x, t + k), Vector2(x, y - k), Vector2(x - k, y), Vector2(l + k, y), Vector2(l, y - k), Vector2(l, t + k)])
		Glyph.SIGNATURE:
			var p := _hud.action_point
			var mid := (t + y) / 2.0  # tune-ok
			return PackedVector2Array([Vector2(l + p, t), Vector2(x - p, t), Vector2(x, mid), Vector2(x - p, y), Vector2(l + p, y), Vector2(l, mid)])
	return PackedVector2Array([Vector2(l, t), Vector2(x, t), Vector2(x, y), Vector2(l, y)])


func _draw() -> void:
	var fill := _hud.action_normal_color
	var line := _hud.action_border_color
	match get_draw_mode():
		DRAW_DISABLED:
			fill = _hud.action_disabled_color
			line = _hud.card_idle_border_color.darkened(0.4)  # tune-ok
		DRAW_PRESSED, DRAW_HOVER_PRESSED:
			fill = _hud.action_selected_color
			line = _hud.action_selected_border_color
		DRAW_HOVER:
			fill = _hud.action_hover_color
			line = _hud.pip_flash_color
	var width := _hud.action_heavy_line_width if _glyph == Glyph.HEAVY else _hud.action_line_width
	var points := outline_points(width / 2.0)  # tune-ok
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, line, width, true)
	if _glyph == Glyph.SIGNATURE:
		var inner := outline_points(width + _hud.action_inner_line_gap)
		inner.append(inner[0])
		draw_polyline(inner, line, 1.0, true)  # tune-ok


func _make_custom_tooltip(for_text: String) -> Object:
	var panel := PanelContainer.new()
	panel.theme = HudKit.theme_for(_hud)
	panel.add_theme_stylebox_override("panel", HudKit.panel_style(_hud, _hud.panel_color, _hud.action_selected_border_color, 12))  # tune-ok
	var box := VBoxContainer.new()
	panel.add_child(box)
	var title := skill.display_name if skill != null else _name.text
	box.add_child(HudKit.label(_hud, title, _hud.tooltip_font_size + 4))  # tune-ok
	var body := Label.new()
	body.text = for_text
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = _hud.tooltip_width
	body.add_theme_font_size_override("font_size", _hud.tooltip_font_size)
	body.add_theme_color_override("font_color", _hud.text_color)
	box.add_child(body)
	if skill != null and skill.skill_point_change != 0:
		var cost := "Spends %d skill point%s" % [-skill.skill_point_change, "" if skill.skill_point_change == -1 else "s"] if skill.skill_point_change < 0 else "Gives %d skill point%s" % [skill.skill_point_change, "" if skill.skill_point_change == 1 else "s"]
		box.add_child(HudKit.label(_hud, cost, _hud.tooltip_font_size, _hud.cost_spend_color if skill.skill_point_change < 0 else _hud.cost_gain_color))
	return panel


## The move's drawn symbol: slashes for basic and light, a big smash for heavy, a star for the
## signature, two arrows for swap. Placeholder art in the style of a mobile-RPG skill icon.
class Icon extends Control:
	var _hud: HudConfig
	var _glyph: ActionButton.Glyph
	## The move's skill icon picture; null = draw the symbol.
	var texture: Texture2D
	## Draw a small padlock instead of the move's symbol.
	var locked := false

	func setup(hud: HudConfig, glyph: ActionButton.Glyph) -> void:
		_hud = hud
		_glyph = glyph
		custom_minimum_size = Vector2.ONE * hud.action_icon_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := _hud.action_icon_size
		var c := size / 2.0  # tune-ok
		draw_circle(c, s * 0.5, _hud.panel_color.darkened(0.4))  # tune-ok
		draw_arc(c, s * 0.5 - 1.0, 0.0, TAU, 32, _hud.action_border_color, 2.0, true)  # tune-ok
		if locked:
			var dim := _hud.dim_text_color
			draw_arc(c + Vector2(0, -0.08) * s, s * 0.14, PI, TAU, 16, dim, 3.0, true)  # tune-ok
			draw_rect(Rect2(c + Vector2(-0.2, -0.08) * s, Vector2(0.4, 0.3) * s), dim)  # tune-ok
			return
		if texture != null:
			draw_texture_rect(texture, Rect2(Vector2.ZERO, Vector2.ONE * s), false)
			return
		var col := _hud.text_color
		match _glyph:
			ActionButton.Glyph.BASIC:
				draw_line(c + Vector2(-0.22, 0.22) * s, c + Vector2(0.22, -0.22) * s, col, 4.0, true)  # tune-ok
			ActionButton.Glyph.LIGHT:
				draw_line(c + Vector2(-0.26, 0.12) * s, c + Vector2(0.12, -0.26) * s, col, 3.5, true)  # tune-ok
				draw_line(c + Vector2(-0.12, 0.26) * s, c + Vector2(0.26, -0.12) * s, col, 3.5, true)  # tune-ok
			ActionButton.Glyph.HEAVY:
				draw_line(c + Vector2(-0.26, 0.26) * s, c + Vector2(0.26, -0.26) * s, col, 8.0, true)  # tune-ok
				draw_line(c + Vector2(-0.26, -0.1) * s, c + Vector2(0.1, 0.26) * s, _hud.card_active_color, 3.0, true)  # tune-ok
			ActionButton.Glyph.SIGNATURE:
				var star := PackedVector2Array()
				for i in 8:  # tune-ok
					var radius := s * (0.34 if i % 2 == 0 else 0.13)  # tune-ok
					var angle := -PI / 2.0 + i * TAU / 8.0  # tune-ok
					star.append(c + Vector2(cos(angle), sin(angle)) * radius)
				draw_colored_polygon(star, _hud.card_active_color)
			ActionButton.Glyph.SWAP:
				draw_line(c + Vector2(-0.26, -0.1) * s, c + Vector2(0.24, -0.1) * s, col, 3.0, true)  # tune-ok
				draw_line(c + Vector2(0.24, -0.1) * s, c + Vector2(0.12, -0.2) * s, col, 3.0, true)  # tune-ok
				draw_line(c + Vector2(0.26, 0.1) * s, c + Vector2(-0.24, 0.1) * s, col, 3.0, true)  # tune-ok
				draw_line(c + Vector2(-0.24, 0.1) * s, c + Vector2(-0.12, 0.2) * s, col, 3.0, true)  # tune-ok


## The cost row: one diamond per skill point spent (blue) or gained (green, with a plus sign).
class CostDots extends Control:
	var _hud: HudConfig
	var _change := 0
	var _unaffordable := false
	var _have := 0

	func setup(hud: HudConfig) -> void:
		_hud = hud
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size.y = hud.cost_dot_size * 2.0  # tune-ok

	func set_cost(change: int, unaffordable: bool, have: int) -> void:
		_change = change
		_unaffordable = unaffordable
		_have = have
		queue_redraw()

	func _draw() -> void:
		var half := _hud.cost_dot_size / 2.0  # tune-ok
		var y := size.y / 2.0  # tune-ok
		var count := absi(_change)
		if count == 0:
			draw_string(get_theme_default_font(), Vector2(0, y + half + 2.0), "no SP", HORIZONTAL_ALIGNMENT_LEFT, -1, _hud.action_small_font_size, _hud.dim_text_color)  # tune-ok
			return
		var spend := _change < 0
		var color := _hud.cost_spend_color if spend else _hud.cost_gain_color
		if _unaffordable:
			color = _hud.hp_low_color
		for i in count:
			var center := Vector2(half + i * (_hud.cost_dot_size + 5.0), y)  # tune-ok
			if spend and i >= _have:
				draw_polyline(HudKit.diamond(center, half) + PackedVector2Array([center + Vector2(0, -half)]), color, 2.0, true)  # tune-ok
			else:
				draw_colored_polygon(HudKit.diamond(center, half), color)
		if not spend:
			draw_string(get_theme_default_font(), Vector2(count * (_hud.cost_dot_size + 5.0) + 4.0, y + half), "+%d SP" % count, HORIZONTAL_ALIGNMENT_LEFT, -1, _hud.action_small_font_size, color)  # tune-ok
		elif _unaffordable:
			draw_string(get_theme_default_font(), Vector2(count * (_hud.cost_dot_size + 5.0) + 4.0, y + half), "needs %d SP" % count, HORIZONTAL_ALIGNMENT_LEFT, -1, _hud.action_small_font_size, color)  # tune-ok
