class_name SupportCard
extends Control
## One supporter as a round icon at the end of the back-row chips: face or initial, with a ring that shows the
## charge (a permanent buff has a full dim ring). The name and skill are in the tooltip. The ring only changes
## from played-back events (the sim runs ahead of the screen), and flashes when it fires.

var unit: Combatant
var _config: BattlePresentationConfig
var _shown_charge := 0
var _initial := ""
var _texture: Texture2D
var _color: Color


func setup(combatant: Combatant, presentation: BattlePresentationConfig) -> void:
	unit = combatant
	_config = presentation
	var hud := presentation.hud
	custom_minimum_size = Vector2.ONE * presentation.support_icon_size
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_PASS
	_color = HudKit.portrait_color(unit, hud, presentation.turn_strip_fallback_color)
	_initial = HudKit.initial(unit)
	if unit.skin != null:
		_texture = unit.skin.portrait
	var skill := unit.support_skill
	var short := SupportText.short_label(skill) if skill != null else ""
	tooltip_text = "%s: %s" % [unit.display_name, short]
	set_charge(unit.charge)


func set_charge(value: int) -> void:
	_shown_charge = value
	queue_redraw()


## The played-back SUPPORT_FIRED: a short flash and the ring drops to what is left.
func flash(charge_after: int) -> Tween:
	set_charge(charge_after)
	modulate = Color(2.2, 2.2, 1.2)  # tune-ok
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, _config.support_flash_time)  # tune-ok
	return tween


func _draw() -> void:
	var hud := _config.hud
	var center := size / 2.0  # tune-ok
	var width := _config.support_ring_width
	var radius := size.x / 2.0 - width  # tune-ok
	draw_circle(center, radius, _color.darkened(0.25))  # tune-ok
	if _texture != null:
		var circle := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in 32:  # tune-ok
			var at := Vector2.from_angle(TAU * i / 32.0)  # tune-ok
			circle.append(center + at * radius)
			uvs.append(Vector2.ONE * 0.5 + at * 0.5)  # tune-ok
		draw_colored_polygon(circle, hud.text_color, uvs, _texture)
	else:
		var font := get_theme_default_font()
		var font_size := int(radius)
		var width_px := font.get_string_size(_initial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, center + Vector2(-width_px / 2.0, font_size / 3.0), _initial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, hud.text_color)  # tune-ok
	draw_arc(center, radius + width / 2.0, 0.0, TAU, 32, _config.bar_background_color, width, true)  # tune-ok
	var skill := unit.support_skill
	if skill == null or not skill.is_charging_support():
		draw_arc(center, radius + width / 2.0, 0.0, TAU, 32, Color(_config.support_charge_color, 0.45), width, true)  # tune-ok
		return
	var share := clampf(float(_shown_charge) / float(maxi(skill.charge_needed, 1)), 0.0, 1.0)  # tune-ok
	if share > 0.0:
		draw_arc(center, radius + width / 2.0, -PI / 2.0, -PI / 2.0 + TAU * share, 32, _config.support_charge_color, width, true)  # tune-ok
