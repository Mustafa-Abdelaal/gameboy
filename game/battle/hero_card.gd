class_name HeroCard
extends Button
## One hero's card along the bottom-left: a round portrait that fills up with energy
## from the bottom, with an energy ring around it (when the ultimate is ready the ring glows and pulses, light
## sweeps over the face and a "Q ULT" button appears on it), name, HP bar with a
## lagging damage trail, status chips. The hero whose turn it is has a gold edge; a fallen hero is
## greyed. Pressing the card fires a ready ultimate (the battle checks with the sim) or, while
## swapping, picks this hero. Back-row heroes use a small card (name and thin bar only).

var unit: Combatant
var ult_ready := false
var _shown_hp := 0
var _shown_energy := 0
var _config: BattlePresentationConfig
var _hud: HudConfig
var _hp: TrailBar
var _name: Label
var _ring: EnergyRing
var _pill: Button
var _compact := false
var _active := false
var _picked := false
var _hotkey := ""
var chips: StatusChips
var _shake_left := 0.0
var _shake_pixels := 0.0
var _shake_base := Vector2.ZERO
var _target_tag: Label


## Only a shake needs the frame callback. Set here: Godot turns it on again when the card enters the
## tree, and an idle card must never write its position (the row container owns it).
func _ready() -> void:
	set_process(false)


func setup(combatant: Combatant, presentation: BattlePresentationConfig, hotkey := "") -> void:
	unit = combatant
	_config = presentation
	_hud = presentation.hud
	_hotkey = hotkey
	custom_minimum_size = _hud.card_size
	focus_mode = Control.FOCUS_NONE
	set_meta("no_fx", true)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)  # tune-ok
	add_child(margin)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)  # tune-ok
	margin.add_child(row)
	_ring = EnergyRing.new()
	_ring.setup(unit, _hud, presentation)
	row.add_child(_ring)
	_pill = Button.new()
	_pill.set_meta("no_fx", true)
	_pill.focus_mode = Control.FOCUS_NONE
	_pill.custom_minimum_size = _hud.ult_pill_size
	_pill.size = _hud.ult_pill_size
	_pill.add_theme_font_size_override("font_size", _hud.ult_font_size)
	_pill.add_theme_color_override("font_color", _hud.outline_color)
	_pill.add_theme_color_override("font_hover_color", _hud.outline_color)
	_pill.add_theme_color_override("font_pressed_color", _hud.outline_color)
	_pill.add_theme_color_override("font_disabled_color", _hud.dim_text_color)
	var pill_style := HudKit.panel_style(_hud, presentation.ult_ready_color, _hud.pip_flash_color, 2)  # tune-ok
	_point(pill_style)
	_pill.add_theme_stylebox_override("normal", pill_style)
	_pill.add_theme_stylebox_override("hover", pill_style)
	_pill.add_theme_stylebox_override("pressed", pill_style)
	var off_style := HudKit.panel_style(_hud, _hud.ring_empty_color, _hud.card_idle_border_color, 2)  # tune-ok
	_point(off_style)
	_pill.add_theme_stylebox_override("disabled", off_style)
	_pill.pressed.connect(func() -> void: pressed.emit())
	_pill.visible = false
	_ring.add_child(_pill)
	_ring.pill = _pill
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 3)  # tune-ok
	row.add_child(column)
	_name = HudKit.label(_hud, unit.display_name, _hud.card_name_font_size)
	_name.clip_text = true
	column.add_child(_name)
	_hp = TrailBar.new()
	_hp.setup(_hud, presentation.party_hp_color, presentation.bar_background_color, _hud.card_hp_height, _hud.card_hp_font_size, true)
	column.add_child(_hp)
	chips = StatusChips.new()
	column.add_child(chips)
	chips.setup(presentation, true)
	set_hp(unit.hp, unit.max_hp)
	set_energy(unit.energy, unit.max_energy, false)
	_apply_style()


## The ultimate's shape, the same as its action button: pointed left and right ends.
func _point(style: StyleBoxFlat) -> void:
	style.set_corner_radius_all(int(_hud.ult_pill_size.y / 2.0))  # tune-ok


## Back-row look: a smaller card (size and font from the presentation config), no portrait.
func set_compact(on: bool) -> void:
	_compact = on
	custom_minimum_size = _config.back_card_size if on else _hud.card_size
	_ring.visible = not on
	_hp.custom_minimum_size.y = _config.back_card_bar_height if on else _hud.card_hp_height
	_hp.font_size = 0 if on else _hud.card_hp_font_size
	_hp.queue_redraw()
	if on:
		_name.add_theme_font_size_override("font_size", _config.back_card_font_size)
	else:
		_name.add_theme_font_size_override("font_size", _hud.card_name_font_size)
	chips.setup(_config, true)
	_refresh()


func set_hotkey(hotkey: String) -> void:
	_hotkey = hotkey
	_refresh()


func set_active(on: bool) -> void:
	_active = on
	_apply_style()


## The player is aiming at this hero: a green outline.
func set_picked(on: bool) -> void:
	if on == _picked:
		return
	_picked = on
	_apply_style()


func set_hp(value: int, max_value: int) -> void:
	_shown_hp = value
	_hp.set_value(float(value), float(max_value))
	_refresh()


func set_energy(value: int, max_value: int, animate := true) -> void:
	_shown_energy = value
	_ring.set_energy(value, max_value, animate)
	_refresh()


## The boss is aiming at this hero: a tag on the card's top edge. An empty text takes it off.
func set_target_mark(text: String, color := Color.WHITE, font_size := 0) -> void:
	if _target_tag != null:
		_target_tag.queue_free()
		_target_tag = null
	if text == "":
		return
	_target_tag = HudKit.label(_hud, text, font_size)
	_target_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_tag.add_theme_stylebox_override("normal", HudKit.panel_style(_hud, color, _hud.text_color, 1))
	add_child(_target_tag)
	var tag_size := _target_tag.get_combined_minimum_size()
	_target_tag.position = Vector2(custom_minimum_size.x - tag_size.x, -tag_size.y / 2.0)  # tune-ok


## The card jolts sideways and settles (the hero was hit). Numbers: HudConfig card_hit_shake_*.
func shake(heavy: bool) -> void:
	if _shake_left <= 0.0:
		_shake_base = position
	_shake_pixels = _hud.card_hit_shake_heavy_pixels if heavy else _hud.card_hit_shake_pixels
	_shake_left = _hud.card_hit_shake_time
	set_process(_shake_left > 0.0)


func _process(delta: float) -> void:
	_shake_left -= delta
	if _shake_left <= 0.0:
		position = _shake_base
		set_process(false)
		return
	var left := _shake_left / _hud.card_hit_shake_time
	var swing := sin(TAU * _hud.card_hit_shake_frequency * (_hud.card_hit_shake_time - _shake_left))
	position = _shake_base + Vector2(_shake_pixels * left * swing, 0.0)


func _apply_style() -> void:
	var border := _hud.card_idle_border_color
	if ult_ready:
		border = _config.ult_ready_color
	if _active:
		border = _hud.card_active_color
	if _picked:
		border = _hud.reticle_ally_color
	var style := HudKit.panel_style(_hud, _hud.panel_color, border, 0)
	if _active or _picked:
		style.set_border_width_all(_hud.panel_border_width * 2)  # tune-ok
		style.bg_color = _hud.panel_color.lightened(0.12)  # tune-ok
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(state, style)


func refresh() -> void:
	_refresh()


func _refresh() -> void:
	var ult := unit.move_of_kind(MoveData.Kind.ULTIMATE)
	ult_ready = _shown_hp > 0 and ult != null and _shown_energy >= ult.energy_cost
	_ring.set_ready(ult_ready)
	set_meta("silent_press", unit.is_locked(MoveData.Kind.ULTIMATE))  # a locked one only says "not allowed" (BattleHud)
	_pill.visible = ult_ready and not _compact
	_pill.text = "%s  ULT" % _hotkey if _hotkey != "" else "ULT"
	var ring_total := _hud.card_portrait_size + _hud.ult_glow_width * 2.0 + _hud.card_ring_width * 2.0  # tune-ok
	var room := (_config.back_card_size.x - 16.0) if _compact else (_hud.card_size.x - 16.0 - 10.0 - ring_total)  # tune-ok
	HudKit.fit(_hud, _name, unit.display_name + ("  ULT" if _compact and ult_ready else ""), _config.back_card_font_size if _compact else _hud.card_name_font_size, room)
	modulate = Color(1, 1, 1, 1) if _shown_hp > 0 else Color(0.6, 0.6, 0.6, _hud.card_dead_alpha)  # tune-ok
	_apply_style()


## The portrait circle with the energy ring around it. Draws the ring and the portrait filled to the energy
## share, and a pulsing glow ring and a sweep of light while the ultimate is ready. Holds the ULT pill at its bottom.
class EnergyRing extends Control:
	var pill: Button
	var _hud: HudConfig
	var _color_ring: Color
	var _portrait: Color
	var _initial := ""
	var _texture: Texture2D
	var _ready_color: Color
	var share := 0.0:
		set(v):
			share = v
			queue_redraw()
	var glow := 0.0:
		set(v):
			glow = v
			queue_redraw()
	## Where the band of light is: 0 = just before the portrait, 1 = just past it.
	var shine := 0.0:
		set(v):
			shine = v
			queue_redraw()
	var _ready := false
	var _tween: Tween
	var _glow_tween: Tween
	var _shine_tween: Tween

	func setup(unit: Combatant, hud: HudConfig, config: BattlePresentationConfig) -> void:
		_hud = hud
		_color_ring = config.energy_color
		_ready_color = config.ult_ready_color
		_portrait = HudKit.portrait_color(unit, hud, config.turn_strip_fallback_color)
		_initial = HudKit.initial(unit)
		if unit.skin != null:
			_texture = unit.skin.portrait
		var total := hud.card_portrait_size + hud.ult_glow_width * 2.0 + hud.card_ring_width * 2.0  # tune-ok
		custom_minimum_size = Vector2(total, total)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(_place_pill)

	func set_energy(value: int, max_value: int, animate: bool) -> void:
		var target := float(value) / float(maxi(max_value, 1))  # tune-ok
		if _tween != null:
			_tween.kill()
		if not animate or not is_inside_tree():
			share = target
			return
		_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(self, "share", target, _hud.hp_trail_time)

	func set_ready(on: bool) -> void:
		if on == _ready:
			return
		_ready = on
		if _glow_tween != null:
			_glow_tween.kill()
		if _shine_tween != null:
			_shine_tween.kill()
		shine = 0.0
		if on and is_inside_tree():
			_glow_tween = create_tween().set_loops()
			_glow_tween.tween_property(self, "glow", 1.0, _hud.ult_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
			_glow_tween.tween_property(self, "glow", 0.0, _hud.ult_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
			_shine_tween = create_tween().set_loops()
			_shine_tween.tween_property(self, "shine", 1.0, _hud.ult_shine_time).from(0.0)
			_shine_tween.tween_interval(maxf(_hud.ult_shine_every - _hud.ult_shine_time, 0.0))
		else:
			glow = 0.0

	func _place_pill() -> void:
		if pill != null:
			pill.position = Vector2((size.x - pill.size.x) / 2.0, size.y - pill.size.y * 0.75)  # tune-ok

	func _draw() -> void:
		var center := size / 2.0  # tune-ok
		var radius := _hud.card_portrait_size / 2.0  # tune-ok
		var ring_radius := radius + _hud.card_ring_width / 2.0 + 2.0  # tune-ok
		if _ready:
			draw_arc(center, ring_radius + _hud.ult_glow_width * 0.5, 0.0, TAU, 48, Color(_ready_color, 0.25 + 0.5 * glow), _hud.ult_glow_width * (1.0 + glow * 0.5), true)  # tune-ok
		# Energy is cut into blocks, so it never reads like the HP bar; a block fills part by part.
		var block := TAU / _hud.energy_segments
		var gap := deg_to_rad(_hud.energy_segment_gap_degrees)
		for i in _hud.energy_segments:
			var from := -PI / 2.0 + i * block + gap / 2.0  # tune-ok
			draw_arc(center, ring_radius, from, from + block - gap, 8, _hud.ring_empty_color, _hud.card_ring_width, true)  # tune-ok
			var part := clampf(share * _hud.energy_segments - i, 0.0, 1.0)
			if part > 0.0:
				draw_arc(center, ring_radius, from, from + (block - gap) * part, 8, _ready_color if _ready else _color_ring, _hud.card_ring_width, true)  # tune-ok
		draw_circle(center, radius, _portrait.darkened(0.25))  # tune-ok
		var face := Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)  # tune-ok
		if _texture != null:
			_draw_face(_circle(center, radius), face)
		else:
			var font := get_theme_default_font()
			var font_size := int(radius * 1.2)  # tune-ok
			var text_size := font.get_string_size(_initial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			var at := center + Vector2(-text_size.x / 2.0, text_size.y / 3.0)  # tune-ok
			draw_string_outline(font, at, _initial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _hud.outline_size, _hud.outline_color)
			draw_string(font, at, _initial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _hud.text_color)
		_draw_fill(_circle(center, radius), face)

	## The portrait picture, cut to the circle.
	func _draw_face(circle: PackedVector2Array, face: Rect2) -> void:
		var uvs := PackedVector2Array()
		for point in circle:
			uvs.append((point - face.position) / face.size)
		draw_colored_polygon(circle, _hud.text_color, uvs, _texture)

	## The part still to fill is dark, with a bright line on top of the full part; when the ultimate is ready
	## nothing is dark and a band of light crosses the face.
	func _draw_fill(circle: PackedVector2Array, face: Rect2) -> void:
		if not _ready:
			var level := face.end.y - face.size.y * clampf(share, 0.0, 1.0)
			_draw_inside(circle, Rect2(face.position, Vector2(face.size.x, level - face.position.y)), 0.0, Color(_hud.outline_color, _hud.ult_unfilled_dark))
			if share > 0.0 and share < 1.0:
				_draw_inside(circle, Rect2(face.position.x, level, face.size.x, _hud.ult_fill_line_width), 0.0, _color_ring)
			return
		if shine <= 0.0 or shine >= 1.0:
			return
		var lean := face.size.x * _hud.ult_shine_lean
		var wide := face.size.x * _hud.ult_shine_width
		var x := lerpf(face.position.x - wide - lean, face.end.x, shine)
		_draw_inside(circle, Rect2(x, face.position.y, wide, face.size.y), lean, _hud.ult_shine_color)

	## `box` (its top edge pushed `lean` pixels right) in one colour, cut to the circle.
	func _draw_inside(circle: PackedVector2Array, box: Rect2, lean: float, color: Color) -> void:
		if box.size.x <= 0.0 or box.size.y <= 0.0:
			return
		var slab := PackedVector2Array([box.position + Vector2(lean, 0), Vector2(box.end.x + lean, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
		for part in Geometry2D.intersect_polygons(circle, slab):
			draw_colored_polygon(part, color)

	static func _circle(center: Vector2, radius: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in 48:  # tune-ok
			out.append(center + Vector2.from_angle(TAU * i / 48.0) * radius)  # tune-ok
		return out
