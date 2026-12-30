class_name HeroTile
extends RefCounted
## A hero's picture on a leaning tile, or without one the colour with the first letter: on the result screen and
## on the "who steps in" cards. `shade` above 0 takes the colour out (a fallen hero) and darkens to that share.


static func make(hud: HudConfig, unit: Combatant, side: float, letter_size: int, shade := 0.0) -> Control:
	var tile := Control.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.custom_minimum_size = Vector2(side, side)
	var back := HudKit.portrait_color(unit, hud, hud.panel_color)
	var picture: Texture2D = unit.skin.portrait if unit.skin != null else null
	tile.draw.connect(func() -> void:
		var box := Rect2(Vector2.ZERO, tile.size)
		Slant.fill(tile, box, back)
		if picture != null:
			Slant.picture(tile, box, picture))
	if shade > 0.0:
		var grey := ShaderMaterial.new()
		grey.shader = preload("res://game/battle/grey.gdshader")
		grey.set_shader_parameter(&"shade", shade)
		tile.material = grey
	if picture == null:
		var letter := Label.new()
		letter.text = HudKit.initial(unit)
		letter.add_theme_font_size_override("font_size", letter_size)
		letter.set_anchors_preset(Control.PRESET_FULL_RECT)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tile.add_child(letter)
	return tile
