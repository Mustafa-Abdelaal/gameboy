class_name ActionButton
extends Button
## One round move button of the bottom-right cluster, as in Star Rail. Each kind has its own rim (basic a thin
## ring, light a double ring with two slashes, heavy a thick notched ring), a key badge, the move's short name
## under it and, on the picked one, what it hits. The picked button is bigger with a gold rim; one the squad
## cannot pay is dim with a red cost. The battle gives it a move with show_move(); the HUD places it.

enum Glyph { BASIC, LIGHT, HEAVY, SIGNATURE, SWAP, AIM }

## A locked button was clicked (the hero has no move in this slot yet).
signal locked_pressed
## A move the squad cannot pay for was clicked.
signal denied_pressed

var skill: MoveData
var locked := false
var _hud: HudConfig
var _glyph: Glyph
var _title: String
var _icon: Icon
var _name: Label
var _detail: Label
var _badge: Label
var _center: Vector2
var _diameter := 0.0
var _picked := false
var _unaffordable := false
var _pop_tween: Tween
var _grow_tween: Tween


## `center` is where the button's middle sits, in its parent.
func setup(hud: HudConfig, glyph: Glyph, title: String, hotkey: String, center: Vector2) -> void:
	_hud = hud
	_glyph = glyph
	_title = title
	_center = center
	focus_mode = Control.FOCUS_NONE
	toggle_mode = glyph != Glyph.AIM
	set_meta("no_fx", true)  # this button animates itself
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())  # _draw() draws the round shape
	UiFx.press_on(self)
	_icon = Icon.new()
	_icon.setup(hud, glyph)
	add_child(_icon)
	_name = HudKit.label(hud, title, hud.action_font_size)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_name)
	_detail = HudKit.label(hud, "", hud.action_small_font_size, hud.dim_text_color)
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plate := StyleBoxFlat.new()  # the arena's floor lines must not shine through the words
	plate.bg_color = hud.action_normal_color
	plate.set_corner_radius_all(int(hud.action_detail_pad))
	plate.content_margin_left = hud.action_detail_pad
	plate.content_margin_right = hud.action_detail_pad
	_detail.add_theme_stylebox_override("normal", plate)
	_detail.add_to_group(CompactHud.HIDE_GROUP)
	add_child(_detail)
	_badge = HudKit.label(hud, hotkey, hud.hotkey_font_size, hud.key_cap_text_color)
	_badge.add_theme_constant_override("outline_size", 0)  # tune-ok
	var cap := HudKit.panel_style(hud, hud.key_cap_color, hud.key_cap_color, 0, hud.panel_cut_small)
	cap.content_margin_left = hud.key_cap_padding.x
	cap.content_margin_right = hud.key_cap_padding.x
	_badge.add_theme_stylebox_override("normal", cap)
	add_child(_badge)
	_set_diameter(_base_diameter(false))


func _base_diameter(picked: bool) -> float:
	match _glyph:
		Glyph.SIGNATURE:
			return _hud.signature_picked_diameter if picked else _hud.signature_diameter
		Glyph.SWAP:
			return _hud.swap_diameter
		Glyph.AIM:
			return _hud.aim_diameter
	return _hud.action_picked_diameter if picked else _hud.action_diameter


func _set_diameter(value: float) -> void:
	_diameter = value
	custom_minimum_size = Vector2.ONE * value
	size = custom_minimum_size
	position = _center - size / 2.0  # tune-ok
	pivot_offset = size / 2.0  # tune-ok
	var icon := value * _hud.action_icon_share
	_icon.side = icon
	_icon.size = Vector2.ONE * icon
	_icon.position = (size - _icon.size) / 2.0  # tune-ok
	_icon.queue_redraw()
	_place_label(_name, value)
	_place_label(_detail, value + _name.get_combined_minimum_size().y)
	_badge.reset_size()
	_badge.position = Vector2(value, 0) - Vector2(_badge.size.x * 0.8, _badge.size.y * 0.1)  # tune-ok
	queue_redraw()


func _place_label(label: Label, top: float) -> void:
	label.reset_size()
	label.size.x = _hud.action_name_width  # a clipped label has no width of its own; a wider one keeps its own
	label.position = Vector2((_diameter - label.size.x) / 2.0, top)  # tune-ok


func _grow(picked: bool) -> void:
	if picked == _picked:
		return
	_picked = picked
	if _grow_tween != null:
		_grow_tween.kill()
	if not is_inside_tree():
		_set_diameter(_base_diameter(picked))
		return
	_grow_tween = create_tween()
	_grow_tween.tween_method(_set_diameter, _diameter, _base_diameter(picked), _hud.action_grow_time)


## The name of the button's key, for the device in use.
func set_key(key: String) -> void:
	_badge.text = key
	_badge.reset_size()
	_badge.position = Vector2(_diameter, 0) - Vector2(_badge.size.x * 0.8, _badge.size.y * 0.1)  # tune-ok


## The aimed ultimate's two keys: the cast key under it, the hero's own in the badge.
func set_aim_keys(cast_key: String, ult_key: String) -> void:
	_badge.visible = ult_key != ""
	set_key(ult_key)
	_show_detail(cast_key)


## The cast: the button presses in and comes back (the bar fades meanwhile; nothing waits for it).
func press_in() -> void:
	if not is_inside_tree():
		return
	var tween := create_tween()
	var half := _hud.action_press_time / 2.0  # tune-ok
	tween.tween_property(self, "scale", Vector2.ONE * _hud.action_press_scale, half)
	tween.tween_property(self, "scale", Vector2.ONE, half)


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size / 2.0) <= _diameter / 2.0  # tune-ok


## Fills the button with `move` (null = this slot is not used by the hero).
func show_move(move: MoveData, kind_name: String, usable: bool, selected: bool, targets: Array[Combatant], is_locked := false) -> void:
	skill = move
	locked = is_locked
	_icon.locked = is_locked
	_unaffordable = move != null and not usable
	_icon.texture = move.icon if move != null else null
	_icon.queue_redraw()
	disabled = move == null or not usable
	set_pressed_no_signal(selected)
	modulate.a = 1.0
	_picked = not selected  # so _grow sets the size even when nothing changed
	_grow(selected)
	if move == null:
		_fit_name("Locked" if locked else kind_name)
		_show_detail(kind_name if locked else "")
		tooltip_text = ""
		return
	var move_name := move.display_name.replace(" (placeholder)", "")
	_fit_name(move.short_name if move.short_name != "" else move_name)
	_show_detail(_what_it_does(move, targets) if selected else "")
	tooltip_text = move.description if move.description != "" else move_name


## "One enemy" or "All enemies | 2 hits": who the move lands on (`targets` is the sim's answer) and its hits.
static func _what_it_does(move: MoveData, targets: Array[Combatant]) -> String:
	var parts := PackedStringArray()
	if move.needs_target_choice():
		parts.append("One enemy" if move.targets_opponents() else "One ally")
	elif not targets.is_empty():
		if not targets[0].is_party():
			parts.append("All enemies")
		else:
			parts.append("Self" if targets.size() == 1 else "All allies")
	if move.hit_count() > 0:
		parts.append("%d hit%s" % [move.hit_count(), "" if move.hit_count() == 1 else "s"])
	return " | ".join(parts)


## A disabled button emits no `pressed`, so a click on one is caught here.
func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if locked:
		locked_pressed.emit()
	elif disabled and _unaffordable:
		denied_pressed.emit()


## The whole move name between the neighbours: one line, at a smaller size if need be, else two (never
## three). Only a word that is still too wide at the smallest size is cut.
func _fit_name(text: String) -> void:
	var font := HudKit.theme_for(_hud).default_font
	var width := _hud.action_name_width
	var small := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _hud.action_small_font_size).x
	var words := text.split(" ", false)
	if small <= width or words.size() < 2:  # tune-ok
		HudKit.fit(_hud, _name, text, _hud.action_font_size, width)
		_place_label(_name, _diameter)
		return
	var lines := ""  # the split whose longer line is shortest
	var widest := INF
	for cut in range(1, words.size()):
		var first := " ".join(words.slice(0, cut))
		var second := " ".join(words.slice(cut))
		var longer := maxf(font.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1, _hud.action_font_size).x,
				font.get_string_size(second, HORIZONTAL_ALIGNMENT_LEFT, -1, _hud.action_font_size).x)
		if longer < widest:
			widest = longer
			lines = first + "\n" + second
	var size_now := _hud.action_font_size
	while size_now > _hud.min_fit_font_size and font.get_multiline_string_size(lines, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x > width:
		size_now -= 1
	_name.clip_text = false
	_name.text = lines
	_name.add_theme_font_size_override("font_size", size_now)
	_name.add_theme_constant_override("line_spacing", int(_hud.action_name_line_gap))
	_place_label(_name, _diameter)


func _show_detail(text: String) -> void:
	_detail.text = text
	_detail.visible = text != ""
	_place_label(_detail, _diameter + _name.get_combined_minimum_size().y)


## The Swap button: no move, only an on/off look.
func show_swap(enabled: bool, selected: bool) -> void:
	skill = null
	locked = false
	disabled = not enabled
	set_pressed_no_signal(selected)
	_fit_name(_title)
	_show_detail("")
	tooltip_text = "Swap places with a back-row hero."
	queue_redraw()


## The one big button shown while a called ultimate is aimed: the ultimate's name and the cast key under it.
func show_aim(move: MoveData, cast_key: String, ult_key: String) -> void:
	skill = move
	_icon.texture = move.icon
	var move_name := move.display_name.replace(" (placeholder)", "")
	_fit_name(move.short_name if move.short_name != "" else move_name)
	tooltip_text = move.description if move.description != "" else move_name
	set_aim_keys(cast_key, ult_key)
	_set_diameter(_diameter)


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


func _draw() -> void:
	var fill := _hud.action_normal_color
	var line := _hud.action_border_color
	var gold := _picked or _glyph == Glyph.AIM
	match get_draw_mode():
		DRAW_DISABLED:
			fill = _hud.action_disabled_color
			line = _hud.card_idle_border_color.darkened(0.4)  # tune-ok
		DRAW_PRESSED, DRAW_HOVER_PRESSED:
			fill = _hud.action_selected_color
			gold = true
		DRAW_HOVER:
			fill = _hud.action_hover_color
			line = _hud.pip_flash_color
	var c := size / 2.0  # tune-ok
	var radius := _diameter / 2.0  # tune-ok
	if gold and not disabled:
		line = _hud.action_selected_border_color
		draw_arc(c, radius + _hud.action_glow_width / 2.0, 0.0, TAU, 64, Color(line, 0.3), _hud.action_glow_width, true)  # tune-ok
	draw_circle(c, radius, fill)
	match _glyph:
		Glyph.HEAVY, Glyph.AIM:
			var w := _hud.action_heavy_line_width
			var step := TAU / _hud.action_notches
			for i in _hud.action_notches:
				var from := i * step + deg_to_rad(_hud.action_notch_degrees) / 2.0  # tune-ok
				draw_arc(c, radius - w / 2.0, from, from + step - deg_to_rad(_hud.action_notch_degrees), 16, line, w, true)  # tune-ok
		_:
			var w := _hud.action_line_width
			draw_arc(c, radius - w / 2.0, 0.0, TAU, 64, line, w, true)  # tune-ok
			if _glyph == Glyph.LIGHT or _glyph == Glyph.SIGNATURE:
				draw_arc(c, radius - w - _hud.action_inner_line_gap, 0.0, TAU, 64, line, 1.5, true)  # tune-ok
			if _glyph == Glyph.LIGHT:
				for side: float in [0.0, PI]:
					for k: float in [-1.0, 1.0]:
						var out := Vector2.from_angle(side + k * 0.11)  # tune-ok
						draw_line(c + out.rotated(0.08) * (radius - w * 6.0), c + out.rotated(-0.08) * (radius + w), line, w, true)  # tune-ok
	_draw_cost(c, radius)


## Small diamonds inside the bottom of the circle: blue = spends, green = gives, red = cannot pay.
func _draw_cost(c: Vector2, radius: float) -> void:
	if skill == null or _glyph == Glyph.AIM or skill.skill_point_change == 0:
		return
	var count := absi(skill.skill_point_change)
	var half := _hud.cost_dot_size / 2.0  # tune-ok
	var step := _hud.cost_dot_size + 3.0  # tune-ok
	var color := _hud.cost_spend_color if skill.skill_point_change < 0 else _hud.cost_gain_color
	if _unaffordable:
		color = _hud.hp_low_color
	var y := c.y + radius * _hud.cost_height_share
	for i in count:
		draw_colored_polygon(HudKit.diamond(Vector2(c.x + (i - (count - 1) / 2.0) * step, y), half), color)  # tune-ok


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
		var spends := skill.skill_point_change < 0
		var count := absi(skill.skill_point_change)
		var cost := "%s %d skill point%s" % ["Spends" if spends else "Gives", count, "" if count == 1 else "s"]
		box.add_child(HudKit.label(_hud, cost, _hud.tooltip_font_size, _hud.cost_spend_color if spends else _hud.cost_gain_color))
	return panel

## The move's drawn symbol: slashes for basic and light, a big smash for heavy, a star for the
## signature, two arrows for swap. Placeholder art in the style of a mobile-RPG skill icon.
class Icon extends Control:
	var _hud: HudConfig
	var _glyph: ActionButton.Glyph
	## The move's skill icon picture; null = draw the symbol.
	var texture: Texture2D
	## The symbol's width: it grows with the button.
	var side := 0.0
	## Draw a small padlock instead of the move's symbol.
	var locked := false

	func setup(hud: HudConfig, glyph: ActionButton.Glyph) -> void:
		_hud = hud
		_glyph = glyph
		side = hud.action_diameter * hud.action_icon_share
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := side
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
			ActionButton.Glyph.HEAVY, ActionButton.Glyph.AIM:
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


