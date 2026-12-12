class_name WeaponBag
extends RefCounted
## The weapon copies you own but nobody holds (RunConfig.weapon_bag_size slots). Drops and purchases
## need a free slot. Weapons that come back from a merged or sold hero are always kept, so the bag can
## briefly hold more than the cap; then new drops and purchases wait until it is under the cap again.

var items: Array[OwnedWeapon] = []
var cap: int


func _init(max_size: int) -> void:
	cap = max_size


func is_full() -> bool:
	return items.size() >= cap


func add(weapon: OwnedWeapon) -> void:
	items.append(weapon)


func count_of(weapon_id: StringName, rank: int) -> int:
	var n := 0
	for w in items:
		if w.data.id == weapon_id and w.rank == rank:
			n += 1
	return n
