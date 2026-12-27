class_name MoveBanner
extends RefCounted
## Where the battle's banner sits and how a move's name looks in it. Top centre; in a boss fight in the left
## column instead, so it never covers the boss. A move's name is underlined in its side's colour.


## `underline` with no alpha leaves the plate as it was made (`plain`).
static func dress(label: Label, hud: HudConfig, plain: StyleBox, underline: Color) -> void:
	var style := plain
	if underline.a > 0.0:
		var line := plain.duplicate() as StyleBoxFlat
		if line != null:
			line.set_border_width_all(0)
			line.border_width_bottom = hud.banner_underline
			line.border_color = underline
			style = line
	label.add_theme_stylebox_override("normal", style)


## Moves the centring box sideways; `boss` puts the banner's left edge at hud.banner_left_boss.
static func place(center: Control, label: Label, hud: HudConfig, boss: bool) -> float:
	var x := 0.0
	if boss:
		x = hud.banner_left_boss - (center.size.x - label.get_combined_minimum_size().x) / 2.0  # tune-ok
	center.position.x = x
	return hud.banner_top_boss if boss else hud.banner_top
