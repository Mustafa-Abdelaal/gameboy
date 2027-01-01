class_name HeroCard
extends Button
## One hero's card along the bottom-left, as in Star Rail: the face, the round ultimate orb that fills up with
## energy from the bottom (with its key number on a badge), the HP number and bar with a lagging damage trail,
## and status chips. No name (it is in the actor line and the tooltip). The hero whose turn it is lifts and gets
## a gold bar; a ready ultimate turns the orb and badge gold and light sweeps across; a fallen hero is greyed.
## Pressing the card fires a ready ultimate (the battle checks with the sim) or, while swapping, picks this
## hero. Back-row heroes use a small chip (face and thin bar).

var unit: Combatant
var ult_ready := false
var _can_ultimate := Callable()  # the sim's can_ultimate for this hero
var chips: StatusChips
var _shown_hp := 0
var _shown_energy := 0
var _config: BattlePresentationConfig
var _hud: HudConfig
var _art: CardArt
var _hp: TrailBar
var _compact := false
var compact_width := 0.0  # of the small chip, set before set_compact(true); 0 = the full back_card_size
var _active := false
var _picked := false
var _hotkey := ""
var _shake_left := 0.0
var _shake_pixels := 0.0
var _shake_base := Vector2.ZERO
var _threat: AdvantageArrow
var _target_tag: Label


## Only a shake needs the frame callback. Set here: Godot turns it on again when the card enters the
## tree, and an idle card must never write its position (the row container owns it).
func _ready() -> void:
	set_process(false)


func setup(combatant: Combatant, presentation: BattlePresentationConfig, hotkey := "", can_ultimate := Callable()) -> void:
	unit = combatant
	_can_ultimate = can_ultimate
	_config = presentation
	_hud = presentation.hud
	_hotkey = hotkey
	focus_mode = Control.FOCUS_NONE
	set_meta("no_fx", true)
	tooltip_text = unit.display_name
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())  # the art below draws the card, so it can lift
	UiFx.press_on(self)
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))
	_art = CardArt.new()
	_art.setup(unit, _hud, presentation)
	add_child(_art)
	_hp = TrailBar.new()
	_art.add_child(_hp)
	_hp.setup(_hud, presentation.party_hp_color, presentation.bar_background_color, _hud.card_hp_rect.size.y, 0, true)
	chips = StatusChips.new()
	_art.add_child(chips)
	chips.setup(presentation, _hud.card_status_size, _hud.card_status_max)
	_place()
	set_hp(unit.hp, unit.max_hp)
	set_energy(unit.energy, unit.max_energy, false)


## The card answers the mouse: it rises and lights up while the pointer is on it.
func _hover(on: bool) -> void:
	var style := UiStyle.get_style()
	offset_transform_enabled = true
	offset_transform_visual_only = true  # the pointer stays on the card while it rises
	var t := create_tween().set_parallel(true)
	var bright := style.hover_brightness if on else 1.0
	t.tween_property(self, "offset_transform_position:y", -style.card_hover_lift if on else 0.0, style.hover_time)
	t.tween_property(_art, "self_modulate", Color(bright, bright, bright), style.hover_time)


## Back-row look: the small chip.
func set_compact(on: bool) -> void:
	_compact = on
	var most := _hud.card_status_max
	if on:  # a narrower chip has room for fewer status pictures
		var full := _config.back_card_size.x - _config.back_card_chips_at.x
		most = maxi(floori(_hud.back_card_status_max * (full - _missing_width()) / full), 1)
	chips.setup(_config, _hud.card_status_size, most)
	_place()
	_refresh()


## How much narrower than back_card_size this chip is.
func _missing_width() -> float:
	return _config.back_card_size.x - compact_width if _compact and compact_width > 0.0 else 0.0


func _place() -> void:
	custom_minimum_size = _config.back_card_size - Vector2(_missing_width(), 0.0) if _compact else _hud.card_size
	_art.size = custom_minimum_size
	_art.compact = _compact
	var bar := _config.back_card_bar if _compact else _hud.card_hp_rect
	bar.size.x -= _missing_width()
	_hp.position = bar.position
	_hp.custom_minimum_size = bar.size
	_hp.size = bar.size
	chips.alignment = BoxContainer.ALIGNMENT_BEGIN
	chips.position = _config.back_card_chips_at if _compact else _hud.card_chips_at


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
	_art.set_hp(value, float(value) <= float(max_value) * _hud.hp_low_share)
	_refresh()


func set_energy(value: int, max_value: int, animate := true) -> void:
	_shown_energy = value
	_art.set_energy(value, max_value, animate)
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
	_art.add_child(_target_tag)
	var tag_size := _target_tag.get_combined_minimum_size()
	_target_tag.position = Vector2(0, -tag_size.y / 2.0)  # over the face side, clear of the orb's key badge  # tune-ok


## A small red arrow while the enemy whose turn it is has the advantage over this hero; 1 or less takes it off.
func set_threat(multiplier: float) -> void:
	if _threat == null:
		_threat = AdvantageArrow.new()
		_threat.setup(_hud, false)
		_art.add_child(_threat)
		_threat.position = _hud.card_threat_position
	# Drawn pointing down: it is the hero who is at a disadvantage.
	_threat.set_value(1.0 / multiplier if multiplier > 1.0 else 1.0)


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
	_art.position.y = -_hud.card_lift if _active and not _compact else 0.0
	_art.set_frame(border, _active or _picked, _active)


func refresh() -> void:
	_refresh()


func _refresh() -> void:
	var ult := unit.move_of_kind(MoveData.Kind.ULTIMATE)
	# The shown numbers keep the glow from lighting before the bars get there; the rules are the sim's.
	ult_ready = _shown_hp > 0 and ult != null and _shown_energy >= ult.energy_cost and not unit.in_back_row \
			and (not _can_ultimate.is_valid() or _can_ultimate.call(unit))
	_art.set_ready(ult_ready)
	_art.set_hotkey(_hotkey)
	set_meta("silent_press", unit.is_locked(MoveData.Kind.ULTIMATE))  # a locked one only says "not allowed" (BattleHud)
	modulate = Color(1, 1, 1, 1) if _shown_hp > 0 else Color(0.6, 0.6, 0.6, _hud.card_dead_alpha)  # tune-ok
	_apply_style()


## Everything on the card that is drawn by hand: the panel, the face, the ultimate orb and its key badge, the
## HP number and the gold bar of the hero whose turn it is.
class CardArt extends Control:
	var compact := false
	var _hud: HudConfig
	var _config: BattlePresentationConfig
	var _portrait: Color
	var _initial := ""
	var _texture: Texture2D
	var _frame_color: Color
	var _strong := false
	var _turn := false
	var _hp_value := 0
	var _hp_low := false
	var _hotkey := ""
	## Energy share the orb is filled to.
	var share := 0.0:
		set(v):
			share = v
			queue_redraw()
	var glow := 0.0:
		set(v):
			glow = v
			queue_redraw()
	## Where the band of light is: 0 = just before the orb, 1 = just past it.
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
		_config = config
		_frame_color = hud.card_idle_border_color
		_portrait = HudKit.portrait_color(unit, hud, config.turn_strip_fallback_color)
		_initial = HudKit.initial(unit)
		if unit.skin != null:
			_texture = unit.skin.portrait
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_frame(color: Color, strong: bool, turn: bool) -> void:
		_frame_color = color
		_strong = strong
		_turn = turn
		queue_redraw()

	func set_hp(value: int, low: bool) -> void:
		_hp_value = value
		_hp_low = low
		queue_redraw()

	func set_hotkey(hotkey: String) -> void:
		_hotkey = hotkey
		queue_redraw()

	func set_energy(value: int, max_value: int, animate: bool) -> void:
		var target := clampf(float(value) / float(maxi(max_value, 1)), 0.0, 1.0)  # tune-ok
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
		glow = 0.0
		if on and is_inside_tree():
			_glow_tween = create_tween().set_loops()
			_glow_tween.tween_property(self, "glow", 1.0, _hud.ult_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
			_glow_tween.tween_property(self, "glow", 0.0, _hud.ult_pulse_time * 0.5).set_trans(Tween.TRANS_SINE)  # tune-ok
			_shine_tween = create_tween()  # one sweep of light; the ring keeps pulsing
			_shine_tween.tween_property(self, "shine", 1.0, _hud.ult_shine_time).from(0.0)
		queue_redraw()

	func _draw() -> void:
		var panel := HudKit.panel_style(_hud, _hud.panel_color.lightened(0.12) if _strong else _hud.panel_color, _frame_color, 0)  # tune-ok
		if _strong:
			panel.set_border_width_all(_hud.panel_border_width * 2)  # tune-ok
		draw_style_box(panel, Rect2(Vector2.ZERO, size))
		if compact:
			_draw_face(_config.back_card_face)
			return
		_draw_face(_hud.card_face_rect)
		_draw_number()
		if _turn:
			draw_rect(_hud.card_turn_bar, _hud.card_active_color)
		_draw_orb()
		_draw_badge()

	## The portrait cut to fill `box` without stretching; a plain tile with the initial when there is none.
	func _draw_face(box: Rect2) -> void:
		draw_rect(box, _portrait.darkened(0.25))  # tune-ok
		if _texture == null:
			_draw_text(_initial, box.get_center(), int(box.size.x * 0.6), _hud.text_color, _hud.outline_size)  # tune-ok
			return
		var whole := _texture.get_size()
		var cut := box.size * minf(whole.x / box.size.x, whole.y / box.size.y)
		draw_texture_rect_region(_texture, box, Rect2((whole - cut) / 2.0, cut))  # tune-ok

	## `text` centred on `at`.
	func _draw_text(text: String, at: Vector2, font_size: int, color: Color, outline: int) -> void:
		var font := get_theme_default_font()
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var from := at + Vector2(-width / 2.0, (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0)  # tune-ok
		if outline > 0:
			draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, _hud.outline_color)
		draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

	## Right-aligned just above the HP bar.
	func _draw_number() -> void:
		var font := get_theme_default_font()
		var font_size := HudKit.drawn_size(_hud, _hud.card_hp_number_font_size)
		var text := str(_hp_value)
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var from := Vector2(_hud.card_hp_rect.end.x - width, _hud.card_hp_rect.position.y - font.get_descent(font_size))
		draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _hud.outline_size, _hud.outline_color)
		draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _hud.hp_low_color if _hp_low else _hud.text_color)

	## Dim while filling (only the filled part is coloured); full gold with a pulsing glow and a sweep when ready.
	func _draw_orb() -> void:
		var center := _hud.card_orb_center
		var radius := _hud.card_orb_size / 2.0  # tune-ok
		if _ready:
			draw_arc(center, radius + _hud.ult_glow_width * 0.5, 0.0, TAU, 48, Color(_config.ult_ready_color, 0.25 + 0.5 * glow), _hud.ult_glow_width * (1.0 + glow * 0.5), true)  # tune-ok
		var circle := _circle(center, radius)
		draw_colored_polygon(circle, _hud.ring_empty_color)
		var box := Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)  # tune-ok
		var fill := _config.ult_ready_color if _ready else _config.energy_color
		var level := box.end.y - box.size.y * (1.0 if _ready else share)
		_draw_inside(circle, Rect2(box.position.x, level, box.size.x, box.end.y - level), 0.0, fill if _ready else Color(fill, _hud.card_orb_fill_alpha))
		if not _ready and share > 0.0 and share < 1.0:
			_draw_inside(circle, Rect2(box.position.x, level, box.size.x, _hud.ult_fill_line_width), 0.0, fill)
		var star := PackedVector2Array()
		for i in 8:  # tune-ok
			var reach := radius * (0.62 if i % 2 == 0 else 0.18)  # tune-ok
			star.append(center + Vector2.from_angle(TAU * i / 8.0 - PI / 2.0) * reach)  # tune-ok
		draw_colored_polygon(star, _hud.text_color if _ready or share >= 1.0 else _hud.dim_text_color.darkened(0.2))  # tune-ok
		draw_arc(center, radius, 0.0, TAU, 48, _config.ult_ready_color if _ready else _hud.card_idle_border_color, _hud.card_orb_rim, true)  # tune-ok
		if _ready and shine > 0.0 and shine < 1.0:
			var lean := box.size.x * _hud.ult_shine_lean
			var wide := box.size.x * _hud.ult_shine_width
			var x := lerpf(box.position.x - wide - lean, box.end.x, shine)
			_draw_inside(circle, Rect2(x, box.position.y, wide, box.size.y), lean, _hud.ult_shine_color)

	func _draw_badge() -> void:
		if _hotkey == "":
			return
		var at := _hud.card_orb_center + _hud.card_badge_offset
		draw_circle(at, _hud.card_badge_size / 2.0, _config.ult_ready_color if _ready else _hud.key_cap_color)  # tune-ok
		_draw_text(_hotkey, at, HudKit.drawn_size(_hud, _hud.card_badge_font_size), _hud.key_cap_text_color, 0)

	## `box` (its top edge pushed `lean` pixels right) in one colour, cut to the circle.
	func _draw_inside(circle: PackedVector2Array, box: Rect2, lean: float, color: Color) -> void:
		if box.size.x < 1.0 or box.size.y < 1.0:  # tune-ok
			return
		var slab := PackedVector2Array([box.position + Vector2(lean, 0), Vector2(box.end.x + lean, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
		for part in Geometry2D.intersect_polygons(circle, slab):
			draw_colored_polygon(part, color)

	static func _circle(center: Vector2, radius: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in 48:  # tune-ok
			out.append(center + Vector2.from_angle(TAU * i / 48.0) * radius)  # tune-ok
		return out
