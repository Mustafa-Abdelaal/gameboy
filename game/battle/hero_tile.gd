class_name HeroTile
extends RefCounted
## A hero's picture on a leaning tile, or without one the colour with the first letter: on the result screen and
## on the "who steps in" cards. `shade` above 0 takes the colour out (a fallen hero) and darkens to that share.


## How much of the tile the face fills and where its middle sits, both as shares of the side (look only).
const FACE_SHARE := 0.55  # tune-ok
const FACE_MIDDLE := 0.52  # tune-ok


static func make(hud: HudConfig, unit: Combatant, side: float, letter_size: int, shade := 0.0) -> Control:
	var tile := Control.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.custom_minimum_size = Vector2(side, side)
	var back := HudKit.portrait_color(unit, hud, hud.panel_color)
	var picture: Texture2D = unit.skin.portrait if unit.skin != null else null
	var face: Rect2 = unit.skin.portrait_face if unit.skin != null else Rect2()
	tile.draw.connect(func() -> void:
		var box := Rect2(Vector2.ZERO, tile.size)
		Slant.fill(tile, box, back)
		if picture != null:
			Slant.picture(tile, box, picture, Color.WHITE, face, box.size.y * FACE_SHARE,  # tune-ok
					box.size.y * FACE_MIDDLE, box.size.y))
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
