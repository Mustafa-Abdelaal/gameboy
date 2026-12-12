class_name GalleryLogic
extends RefCounted
## Pure helpers for the Collection screen: which weapons exist, their order, who owns them.


## Weapons sorted by rarity (highest first), then by name.
static func sort_weapons(list: Array) -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	for w in list:
		result.append(w as WeaponData)
	result.sort_custom(func(a: WeaponData, b: WeaponData) -> bool:
		if a.rarity != b.rarity:
			return a.rarity > b.rarity
		return a.display_name < b.display_name)
	return result


## Every weapon in the content registry, sorted.
static func all_weapons() -> Array[WeaponData]:
	return sort_weapons(Content.registry.all_of(&"WeaponData"))


## The weapon whose signature owner is `hero_id` in `list`, or null.
static func weapon_of(hero_id: StringName, list: Array) -> WeaponData:
	for w in list:
		if (w as WeaponData).signature_owner == hero_id:
			return w
	return null


## The signature weapon of a hero from the registry, or null.
static func signature_weapon(hero_id: StringName) -> WeaponData:
	return weapon_of(hero_id, Content.registry.all_of(&"WeaponData"))


## The character who owns `weapon` (signature owner), or null.
static func owner_of(weapon: WeaponData, heroes: Array) -> CharacterData:
	for h in heroes:
		if (h as CharacterData).id == weapon.signature_owner:
			return h
	return null


## Base stats (rank 1) as "HP +120  ATK +27", or "no stats".
static func stats_text(weapon: WeaponData) -> String:
	var parts := PackedStringArray()
	for pair in [["HP", weapon.max_hp], ["ATK", weapon.attack], ["DEF", weapon.defense], ["SPD", weapon.speed]]:
		if pair[1] != 0:
			parts.append("%s %+d" % [pair[0], pair[1]])
	return "  ".join(parts) if not parts.is_empty() else "no stats"
