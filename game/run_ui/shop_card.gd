class_name ShopCard
extends RarityCard
## One hero offer of the character shop: a big portrait, a rarity frame and stars, the price as a
## coin, the attribute badge, a line of role, and how many copies you have towards the next merge
## (the frame glows when this buy merges). A card you can't buy is dimmed and says why. Look only.

var art: Control
var _glow: Panel


## `owned` = copies of rank 1 you hold now, `best` = your highest rank (0 = none), `reason` = why it
## can't be bought ("" when it can).
static func make(config: HubPresentationConfig, hero: CharacterData, rarity: int, price: int, owned: int,
		copies: int, best: int, max_rank: int, reason: String) -> ShopCard:
	var card := ShopCard.new()
	card.setup_frame(config, config.shop_card_size, rarity)
	var box := column(card)
	var picture := PortraitArt.new()
	picture.hero = hero
	picture.custom_minimum_size = Vector2(0, config.shop_art_height)
	box.add_child(picture)
	card.art = picture
	var merges := owned >= copies - 1
	box.add_child(line(hero.display_name, config.card_font_size, Color.WHITE, false))
	box.add_child(line("★".repeat(rarity), config.card_font_size, colour_of(config, rarity).lightened(0.3)))  # tune-ok: stars are rarity
	box.add_child(line(role_of(hero), config.card_small_font_size, Color(1, 1, 1, 0.75), false))  # tune-ok: look only
	var dots := "%s  %d of %d" % [HubCard.pips(owned, copies), owned, copies]
	box.add_child(line(dots, config.card_small_font_size, config.gold_color, false))
	var note := ""
	var note_color := config.gold_color
	if not reason.is_empty():
		note = reason
		note_color = Color(1, 0.6, 0.5)  # tune-ok: look only
	elif merges:
		note = "Buy to merge!"
		note_color = config.merge_glow_color
	elif best > 1:  # tune-ok: rank 1 is the plain copy
		note = "Yours: %s" % HubCard.pips(best, max_rank)
	box.add_child(line(note, config.card_small_font_size, note_color, false))
	if not hero.elements.is_empty():
		var badge := AttributeBadge.make(hero.elements[0], config.coin_size)
		badge.position = Vector2(12, 12)  # tune-ok: top left corner
		badge.size = Vector2.ONE * config.coin_size
		card.add_child(badge)
	var price_coin := coin(config, price)
	price_coin.position = Vector2(config.shop_card_size.x - config.coin_size - 12, 12)  # tune-ok: top right corner
	card.add_child(price_coin)
	card.disabled = not reason.is_empty()
	if card.disabled:
		picture.modulate = config.dim_modulate
	elif merges:
		card._add_glow()
	return card


static func role_of(hero: CharacterData) -> String:
	var icons := AttributeIcons.get_icons()
	var words := PackedStringArray()
	for id in [hero.combat_class, hero.combat_type]:
		if id != &"":
			words.append(icons.name_of(id))
	return " · ".join(words) if not words.is_empty() else WeaponText.class_label(hero.weapon_class)


func _add_glow() -> void:
	_glow = Panel.new()
	_glow.name = "MergeGlow"
	_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := _box(Color.TRANSPARENT, 4, _cfg.merge_glow_color)  # tune-ok: look only
	sb.draw_center = false
	sb.shadow_color = Color(_cfg.merge_glow_color, 0.6)  # tune-ok
	sb.shadow_size = 18  # tune-ok: how far the glow reaches
	_glow.add_theme_stylebox_override("panel", sb)
	add_child(_glow)


func _ready() -> void:
	if _glow != null:
		var t := _glow.create_tween().set_loops()
		t.tween_property(_glow, "modulate:a", 0.25, _cfg.pulse_time)  # tune-ok: low point of the pulse
		t.tween_property(_glow, "modulate:a", 1.0, _cfg.pulse_time)


## Turns the card over from edge-on, `delay` seconds from now.
func turn_over(delay: float) -> void:
	offset_transform_enabled = true
	offset_transform_visual_only = true
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)  # tune-ok: its middle
	offset_transform_scale = Vector2(0, 1)
	create_tween().tween_property(self, "offset_transform_scale", Vector2.ONE, _cfg.flip_time).set_delay(delay)


## The portrait filling its space, cut around the face. Without a picture: the letter square.
class PortraitArt extends Control:
	var hero: CharacterData
	var _texture: Texture2D

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _draw() -> void:
		_texture = CharacterIcon.texture_for(hero)
		if _texture == null:
			var back := CharacterIcon.colour_for(hero)
			draw_rect(Rect2(Vector2.ZERO, size), back)
			var font := ThemeDB.fallback_font
			var font_size := int(size.y * CharacterIcon.LETTER_SHARE)
			draw_string(font, Vector2(0, size.y * 0.7), hero.display_name.left(1), HORIZONTAL_ALIGNMENT_CENTER,  # tune-ok
					size.x, font_size, CharacterIcon.letter_colour(back))
			return
		var full := _texture.get_size()
		var cut := size * minf(full.x / size.x, full.y / size.y)
		var at := Vector2((full.x - cut.x) / 2.0, 0.0)  # tune-ok: middle, from the top
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.13, 0.18))  # tune-ok: behind a cut-out portrait
		draw_texture_rect_region(_texture, Rect2(Vector2.ZERO, size), Rect2(at, cut))
