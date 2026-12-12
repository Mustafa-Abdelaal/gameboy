class_name WeaponText
extends RefCounted
## Words for weapons on the hub screens (equip window, item shop): stars, stats, effects, the
## signature move and what a given hero would get. Text only; the numbers come from the weapon data
## and the run's rank factor.


static func stars(weapon: WeaponData) -> String:
	return "★".repeat(weapon.rarity)


## The weapon name without the "(placeholder)" tag, cut to `max_chars`, for small labels.
static func short_name(weapon: WeaponData, max_chars := 13) -> String:
	var n := weapon.display_name.replace(" (placeholder)", "")
	return n if n.length() <= max_chars else n.substr(0, max_chars - 1) + "…"


static func class_label(weapon_class: StringName) -> String:
	return str(weapon_class).replace("_", " & ").capitalize()


## "HP +120  ATK +27 ..." at `rank` (0 values are left out).
static func stats(weapon: WeaponData, rank: int, run: RunState) -> String:
	var factor := run.weapon_rank_factor(rank)
	var parts := PackedStringArray()
	for pair in [["HP", weapon.max_hp], ["ATK", weapon.attack], ["DEF", weapon.defense], ["SPD", weapon.speed]]:
		var value := roundi(pair[1] * factor)
		if value != 0:
			parts.append("%s %+d" % [pair[0], value])
	return "  ".join(parts) if not parts.is_empty() else "no stats"


## The normal effect: the names of its statuses, or "none".
static func effects(weapon: WeaponData) -> String:
	var names := PackedStringArray()
	for e in weapon.normal_effects:
		names.append(e.display_name if not e.display_name.is_empty() else str(e.id))
	return ", ".join(names) if not names.is_empty() else "none"


## "Signature: Kiana - Starfall Volley" or "" when the weapon has no signature move.
static func signature(weapon: WeaponData) -> String:
	if weapon.signature_move == null:
		return ""
	var owner := Content.registry.character(weapon.signature_owner)
	var owner_name := owner.display_name if owner != null else str(weapon.signature_owner)
	return "Signature (%s only): %s" % [owner_name, weapon.signature_move.display_name]


## [text, color] for what `hero_data` gets from `weapon`: same class "stats + effect" (green), another
## class "stats only", the signature owner also "signature move: <name>".
static func for_hero(weapon: WeaponData, hero_data: CharacterData) -> Array:
	var same_class := hero_data.weapon_class == weapon.weapon_class
	var is_owner := hero_data.id == weapon.signature_owner and weapon.signature_move != null
	var text := "stats + effect" if same_class else "stats only"
	var color := Color(0.5, 0.95, 0.55) if same_class else Color(1, 0.75, 0.4)  # tune-ok: look only
	if is_owner:
		text = "%s, signature move: %s" % [text, weapon.signature_move.display_name]
		color = Color(0.55, 0.9, 1.0)  # tune-ok: look only
	return [text, color]
