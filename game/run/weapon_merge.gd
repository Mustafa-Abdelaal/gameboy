class_name WeaponMerge
extends RefCounted
## Auto-merging of weapons: RunConfig.weapon_merge_copies copies of the same weapon at the same rank
## (in the bag AND held by heroes) become one copy of the next rank. A copy a hero holds survives
## first, so it stays equipped; the used-up copies come from the bag first, then from other heroes.


## Merges until nothing more can merge. Returns how many merges happened.
static func merge(bag: WeaponBag, team: RunTeam, config: RunConfig) -> int:
	if config.weapon_merge_copies < 2:  # tune-ok: fewer than 2 copies can never merge
		return 0
	var merges := 0
	var again := true
	while again:
		again = false
		for weapon in config.weapons:
			for rank in range(1, config.weapon_max_rank):
				if _merge_one(bag, team, config, weapon.id, rank):
					merges += 1
					again = true
	return merges


static func _merge_one(bag: WeaponBag, team: RunTeam, config: RunConfig, weapon_id: StringName, rank: int) -> bool:
	var found: Array = []  # [OwnedWeapon, OwnedHero or null]
	for hero in team.all_heroes():
		if hero.weapon != null and hero.weapon.data.id == weapon_id and hero.weapon.rank == rank:
			found.append([hero.weapon, hero])
	for w in bag.items:
		if w.data.id == weapon_id and w.rank == rank:
			found.append([w, null])
	if found.size() < config.weapon_merge_copies:
		return false
	var to_remove := config.weapon_merge_copies - 1
	var i := found.size() - 1
	while to_remove > 0 and i >= 1:
		var entry: Array = found[i]
		if entry[1] != null:
			(entry[1] as OwnedHero).weapon = null
		else:
			bag.items.erase(entry[0])
		to_remove -= 1
		i -= 1
	(found[0][0] as OwnedWeapon).rank = rank + 1
	return true
