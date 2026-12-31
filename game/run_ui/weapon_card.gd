class_name WeaponCard
extends RarityCard
## One weapon as a card: its picture, name, rarity frame and stars, rank dots and its owner's face.
## In the shop it also carries the price coin and why it can't be bought. The stats and effects are
## in the one detail panel (`detail`) for the highlighted weapon. Look only.


## `price` < 0 = no coin (a weapon you own).
static func make(run: RunState, config: HubPresentationConfig, weapon: OwnedWeapon, size: Vector2, price := -1,
		reason := "") -> WeaponCard:
	var data := weapon.data
	var card := WeaponCard.new()
	card.setup_frame(config, size, data.rarity)
	var box := column(card)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var tint := colour_of(config, data.rarity).lightened(0.45)  # tune-ok: look only
	var glyph := WeaponGlyph.make(data.weapon_class, size.y * config.glyph_share, tint)
	box.add_child(glyph)
	var name_label := line(data.display_name, config.card_small_font_size)
	name_label.max_lines_visible = 2  # tune-ok
	box.add_child(name_label)
	box.add_child(line("★".repeat(data.rarity), config.card_small_font_size, tint))  # tune-ok: stars are rarity
	box.add_child(line(HubCard.pips(weapon.rank, run.config.weapon_max_rank), config.card_small_font_size, config.gold_color))
	if price >= 0:
		box.add_child(line(reason, config.card_small_font_size, Color(1, 0.6, 0.5)))  # tune-ok: look only
		var price_coin := coin(config, price)
		price_coin.position = Vector2(size.x - config.coin_size - 8, 8)  # tune-ok: top right corner
		card.add_child(price_coin)
		card.disabled = not reason.is_empty()
		if card.disabled:
			glyph.modulate = config.dim_modulate
	var hero := Content.registry.character(data.signature_owner)
	if hero != null and data.signature_move != null:
		var face := CharacterIcon.make(hero, config.owner_face_size)
		face.position = Vector2(8, 8)  # tune-ok: top left corner
		face.size = Vector2.ONE * config.owner_face_size
		card.add_child(face)
	return card


## The panel with the words of one weapon (null = `empty` as its only line).
static func detail(run: RunState, config: HubPresentationConfig, weapon: OwnedWeapon, empty := "") -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)  # tune-ok: look only
	if weapon == null:
		box.add_child(line(empty, config.hint_font_size, Color(1, 1, 1, 0.6)))  # tune-ok: look only
		return box
	var data := weapon.data
	var tint := colour_of(config, data.rarity).lightened(0.45)  # tune-ok: look only
	box.add_child(line("%s  %s   %s   %s" % [data.display_name, WeaponText.stars(data),
			WeaponText.class_label(data.weapon_class), HubCard.pips(weapon.rank, run.config.weapon_max_rank)],
			config.body_font_size, tint))
	box.add_child(line(WeaponText.stats(data, weapon.rank, run), config.card_font_size, Color(0.8, 0.95, 1.0)))  # tune-ok
	box.add_child(line("%s heroes also get: %s" % [WeaponText.class_label(data.weapon_class), WeaponText.effects(data)],
			config.card_small_font_size, Color(1, 1, 1, 0.85)))  # tune-ok: look only
	box.add_child(line(WeaponText.signature(data), config.card_small_font_size, config.gold_color))
	return box
