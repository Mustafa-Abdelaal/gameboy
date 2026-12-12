class_name Bench
extends RefCounted
## The waiting slots (RunConfig.bench_size). A slot holds an OwnedHero or null. Benched heroes do not fight.

var slots: Array[OwnedHero] = []


func _init(size: int) -> void:
	slots.resize(size)


## Index of the first free slot, or -1 when the bench is full.
func free_slot() -> int:
	for i in slots.size():
		if slots[i] == null:
			return i
	return -1


func is_full() -> bool:
	return free_slot() < 0


## Puts a hero in the first free slot. Returns the slot, or -1 when full.
func add(hero: OwnedHero) -> int:
	var i := free_slot()
	if i >= 0:
		slots[i] = hero
	return i


func heroes() -> Array[OwnedHero]:
	var result: Array[OwnedHero] = []
	for h in slots:
		if h != null:
			result.append(h)
	return result
