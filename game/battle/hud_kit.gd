class_name HudKit
extends RefCounted
## Small shared builders for the battle HUD: the panel look, outlined labels and a rounded
## portrait. Every color and size comes from the HudConfig (content/presentation/battle_hud.tres).


static func panel_style(hud: HudConfig, bg: Color, border: Color, margin := 8) -> StyleBoxFlat:  # tune-ok
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(hud.panel_border_width)
	style.set_corner_radius_all(hud.panel_radius)
	style.set_content_margin_all(margin)
	return style


## Sets `text` on `node` at the largest font size (down to hud.min_fit_font_size) that fits `width`
## on one line; if even the smallest does not fit, the text ends in an ellipsis.
static func fit(hud: HudConfig, node: Label, text: String, max_size: int, width: float) -> void:
	node.text = text
	node.clip_text = true
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var font := node.get_theme_default_font()
	var size := max_size
	while size > hud.min_fit_font_size and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	node.add_theme_font_size_override("font_size", size)


static func label(hud: HudConfig, text: String, size: int, color: Color = Color(0, 0, 0, 0)) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color if color.a > 0.0 else hud.text_color)
	node.add_theme_color_override("font_outline_color", hud.outline_color)
	node.add_theme_constant_override("outline_size", hud.outline_size)
	return node


## The colour square with the first letter (or the skin's portrait) that stands in for a face.
static func portrait_color(unit: Combatant, hud: HudConfig, fallback: Color) -> Color:
	if unit.skin != null:
		return unit.skin.placeholder_color
	return fallback


static func initial(unit: Combatant) -> String:
	return unit.display_name.substr(0, 1).to_upper()


## A four-point diamond polygon centred on `center`, `half` tall and wide.
static func diamond(center: Vector2, half: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, -half), center + Vector2(half, 0),
		center + Vector2(0, half), center + Vector2(-half, 0)])
