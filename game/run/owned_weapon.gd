class_name OwnedWeapon
extends RefCounted
## One weapon copy the player owns in a run (in the bag or held by a hero): which weapon and its rank.

var data: WeaponData
## 1 for a fresh copy; each merge adds 1, up to RunConfig.weapon_max_rank.
var rank := 1


static func make(weapon: WeaponData, weapon_rank := 1) -> OwnedWeapon:
	var w := OwnedWeapon.new()
	w.data = weapon
	w.rank = weapon_rank
	return w


func to_dict() -> Dictionary:
	return {"id": str(data.id), "rank": rank}
