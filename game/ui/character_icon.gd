class_name CharacterIcon
extends Control
## A character's small portrait as a Control: the picture when the character has one,
## otherwise a coloured square with the first letter of the name (the colour is the
## default skin's placeholder colour). Never fails: a missing icon or skin is fine.

const FALLBACK_FOLDER := "res://assets/icons/"
const LETTER_SHARE := 0.55  # letter height as a share of the square
const PALE := 0.7  # a square brighter than this gets a dark letter

var leaning := false  ## the letter's square leans like the tiles of team select
var _hero: CharacterData
var _texture: Texture2D  # held: a picture loaded by path and then dropped draws as a white square


## The icon texture of `hero`: the chosen look's own portrait when that isn't the default, else its icon field, else assets/icons/<id>.png if that file
## exists, else the default skin's battle portrait, else null.
static func texture_for(hero: CharacterData) -> Texture2D:
	if hero == null:
		return null
	var look := HeroLooks.chosen(hero)
	if look != null and look != hero.default_skin and look.worn().portrait != null:
		return look.worn().portrait
	if hero.icon != null:
		return hero.icon
	var path := "%s%s.png" % [FALLBACK_FOLDER, hero.id]
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return hero.default_skin.worn().portrait if hero.default_skin != null else null


## Where the face is in that picture (see SkinData.portrait_face). Empty when nobody measured it.
static func face_for(hero: CharacterData) -> Rect2:
	var look := HeroLooks.chosen(hero) if hero != null else null
	return look.worn().portrait_face if look != null else Rect2()


## Builds an icon of `side` pixels for `hero` (null hero gives a grey square).
static func make(hero: CharacterData, side: float) -> CharacterIcon:
	var icon := CharacterIcon.new()
	icon.custom_minimum_size = Vector2(side, side)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_hero(hero)
	return icon


## The square's colour for a hero without a picture, and the letter's colour on it.
static func colour_for(hero: CharacterData) -> Color:
	if hero != null and hero.default_skin != null:
		var own := hero.default_skin.worn().placeholder_color
		if own.get_luminance() <= PALE or hero.elements.is_empty():
			return own
		var config := TeamSelectConfig.get_config()  # a white square: the element's colour, as behind a portrait
		var tinted := config.panel_color.lerp(AttributeIcons.get_icons().colour_of(hero.elements[0]), config.tile_tint)
		return Color(tinted, 1.0)
	return Color(0.4, 0.4, 0.45)


static func letter_colour(back: Color) -> Color:
	return Color(0.1, 0.1, 0.14, 0.9) if back.get_luminance() > PALE else Color(1, 1, 1, 0.9)


func set_hero(hero: CharacterData) -> void:
	_hero = hero
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	_texture = texture_for(_hero)
	if _texture != null:
		draw_rect(rect, Color(0.12, 0.13, 0.18))
		draw_texture_rect(_texture, rect, false)
		return
	var color := colour_for(_hero)
	var letter := "?"
	if _hero != null:
		letter = _hero.display_name.substr(0, 1).to_upper() if not _hero.display_name.is_empty() else "?"
	if leaning:
		Slant.fill(self, rect, color)
	else:
		draw_rect(rect, color)
	var font := ThemeDB.fallback_font
	var font_size := int(size.y * LETTER_SHARE)
	var text_size := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := Vector2((size.x - text_size.x) * 0.5, (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5)
	draw_string(font, baseline, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
			letter_colour(color))
