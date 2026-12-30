class_name KeyCap
extends RefCounted
## One key drawn as a small cap, as in the battle's hint strip. Numbers: content/presentation/battle_hud.tres.


static func make(hud: HudConfig, text: String) -> Label:
	var cap := HudKit.label(hud, text, hud.hint_font_size, hud.key_cap_text_color)
	cap.add_theme_constant_override("outline_size", 0)  # tune-ok
	var back := StyleBoxFlat.new()
	back.bg_color = hud.key_cap_color
	back.set_corner_radius_all(hud.panel_cut_small)
	back.content_margin_left = hud.key_cap_padding.x
	back.content_margin_right = hud.key_cap_padding.x
	cap.add_theme_stylebox_override("normal", back)
	return cap
