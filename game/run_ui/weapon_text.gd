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


## What the heroes of one class are called together: the class "sword" also holds fists, fans and canes,
## so the screens' data gives it a wider name.
static func group_label(weapon_class: StringName) -> String:
	var named: Dictionary = Content.registry.hub_presentation().weapon_group_names
	return named.get(weapon_class, class_label(weapon_class))


## What `weapon` is, in one word or two: its own `kind_name` ("Cane"), else its class ("Sword").
static func kind(weapon: WeaponData) -> String:
	return weapon.kind_name if not weapon.kind_name.is_empty() else class_label(weapon.weapon_class)


## What `hero` fights with: the kind of their own weapon, else the name of their class.
static func hero_kind(hero: CharacterData) -> String:
	for weapon: WeaponData in Content.registry.all_of(&"WeaponData"):
		if weapon.signature_owner == hero.id:
			return kind(weapon)
	return class_label(hero.weapon_class)


## "HP +120  ATK +27 ..." at `rank` (0 values are left out).
static func stats(weapon: WeaponData, rank: int, run: RunState) -> String:
	var parts := PackedStringArray()
	var all := values(weapon, rank, run)
	for stat: String in all:
		if all[stat] != 0:
			parts.append("%s %+d" % [stat, all[stat]])
	return "  ".join(parts) if not parts.is_empty() else "no stats"


## Stat name -> flat bonus at `rank`. A null weapon gives all zeros (empty hands).
static func values(weapon: WeaponData, rank: int, run: RunState) -> Dictionary:
	if weapon == null:
		return {"HP": 0, "ATK": 0, "DEF": 0, "SPD": 0}
	var factor := run.weapon_rank_factor(rank)
	return {"HP": roundi(weapon.max_hp * factor), "ATK": roundi(weapon.attack * factor),
			"DEF": roundi(weapon.defense * factor), "SPD": roundi(weapon.speed * factor)}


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


## [text, color]: the one mark of `hero_data` for `weapon`: "Signature" (its owner), "Class effect"
## (same class) or "Stats only".
static func for_hero(weapon: WeaponData, hero_data: CharacterData) -> Array:
	if hero_data.id == weapon.signature_owner and weapon.signature_move != null:
		return ["Signature", Color(1, 0.84, 0.3)]  # tune-ok: look only
	if hero_data.weapon_class == weapon.weapon_class:
		return ["Class effect", Color(0.5, 0.95, 0.55)]  # tune-ok: look only
	return ["Stats only", Color(1, 0.75, 0.4)]  # tune-ok: look only
