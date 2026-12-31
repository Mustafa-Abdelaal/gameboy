class_name Board
extends RefCounted
## The team positions, same layout as a battle: front row, back row, support zone, in one list.
## Slot index: 0..front-1 front, then the back row, then the support slots.
## The back row only takes heroes with an assist move, the support zone only heroes with a support skill.

enum Zone { FRONT, BACK, SUPPORT }

var slots: Array[OwnedHero] = []
var front_size: int
var back_size: int
var support_size: int


func _init(front: int, back: int, support: int) -> void:
	front_size = front
	back_size = back
	support_size = support
	slots.resize(front + back + support)


func zone_of(slot: int) -> Zone:
	if slot < front_size:
		return Zone.FRONT
	return Zone.BACK if slot < front_size + back_size else Zone.SUPPORT


## True when this character may stand in that slot (the slot may be taken already).
func can_place(character: CharacterData, slot: int) -> bool:
	if slot < 0 or slot >= slots.size():
		return false
	match zone_of(slot):
		Zone.BACK:
			return character.assist != null
		Zone.SUPPORT:
			return character.can_be_support()
	return true


## Every slot in the order a board is filled when nobody chooses: front row, support, back row.
func fill_order() -> Array:
	return range(front_size) + range(front_size + back_size, slots.size()) + range(front_size, front_size + back_size)


## The first slot in fill_order() where the character may stand and which is free, or -1.
func free_slot_for(character: CharacterData) -> int:
	for i: int in fill_order():
		if slots[i] == null and can_place(character, i):
			return i
	return -1


## Heroes of one zone in slot order (empty slots left out).
func heroes_in(zone: Zone) -> Array[OwnedHero]:
	var result: Array[OwnedHero] = []
	for i in slots.size():
		if slots[i] != null and zone_of(i) == zone:
			result.append(slots[i])
	return result


func heroes() -> Array[OwnedHero]:
	var result: Array[OwnedHero] = []
	for h in slots:
		if h != null:
			result.append(h)
	return result
