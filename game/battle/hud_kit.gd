class_name HudKit
extends RefCounted
## Small shared builders for the battle HUD: the panel look, outlined labels and a rounded
## portrait. Every color and size comes from the HudConfig (content/presentation/battle_hud.tres).


## A dark panel with the top-left and bottom-right corners cut on the diagonal (`corner_detail = 1` makes the
## "rounded" corner a straight 45-degree cut). `cut` is the size of the cut; -1 means the HUD's normal cut.
static func panel_style(hud: HudConfig, bg: Color, border: Color, margin := 8, cut := -1) -> StyleBoxFlat:  # tune-ok
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(hud.panel_border_width)
	var size := hud.panel_cut if cut < 0 else cut
	style.corner_radius_top_left = size
	style.corner_radius_bottom_right = size
	style.corner_detail = 1
	style.set_content_margin_all(margin)
	return style


static var _theme_for: HudConfig
static var _theme: Theme


## Set by CompactHud while the window is under hud.compact_window_height.
static var compact := false


## The size to draw text at with draw_string (a Label gets the same from CompactHud).
static func drawn_size(hud: HudConfig, size: int) -> int:
	return maxi(size, hud.compact_min_font_size) if compact else size


## The theme for everything in the battle HUD: the shared menu theme with the HUD theme (Saira font, cut-corner
## panels and buttons) merged over it. Built once per HudConfig, so a hot reload of content/ builds a new one.
static func theme_for(hud: HudConfig) -> Theme:
	if _theme == null or _theme_for != hud:
		var merged: Theme = UiTheme.THEME.duplicate()
		if hud.theme != null:
			merged.merge_with(hud.theme)
		_theme = merged
		_theme_for = hud
	return _theme


## Sets `text` on `node` at the largest font size (down to hud.min_fit_font_size) that fits `width`
## on one line; if even the smallest does not fit, the text ends in an ellipsis.
static func fit(hud: HudConfig, node: Label, text: String, max_size: int, width: float) -> void:
	node.text = text
	node.clip_text = true
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var font := theme_for(hud).default_font  # the label may not be in the tree yet, so ask the HUD theme directly
	var size := maxi(max_size, hud.min_fit_font_size)
	while size > hud.min_fit_font_size and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	node.add_theme_font_size_override("font_size", size)


static func label(hud: HudConfig, text: String, size: int, color: Color = Color(0, 0, 0, 0)) -> Label:
	var node := Label.new()
	node.text = text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", maxi(size, hud.min_font_size))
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
