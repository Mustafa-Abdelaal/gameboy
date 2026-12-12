class_name MetaBonus
extends RefCounted
## What the permanent profile adds to one run, read once when the RunState is created and saved
## with the run. All zero = a run without account progression (the old behaviour).

var squad_slots := 0
var back_slots := 0
var gold := 0
var hp_share := 0.0
var attack_share := 0.0
var discount := 0.0
## Character id (as text) -> permanent star. Adds the in-run star stat bonus, not the star count.
var perm_star: Dictionary = {}


func star_of(character_id: StringName) -> int:
	return int(perm_star.get(str(character_id), 1))


func to_dict() -> Dictionary:
	return {"squad_slots": squad_slots, "back_slots": back_slots, "gold": gold, "hp_share": hp_share,
			"attack_share": attack_share, "discount": discount, "perm_star": perm_star.duplicate()}


static func from_dict(data: Dictionary) -> MetaBonus:
	var b := MetaBonus.new()
	b.squad_slots = int(data.get("squad_slots", 0))
	b.back_slots = int(data.get("back_slots", 0))
	b.gold = int(data.get("gold", 0))
	b.hp_share = float(data.get("hp_share", 0.0))
	b.attack_share = float(data.get("attack_share", 0.0))
	b.discount = float(data.get("discount", 0.0))
	var stars: Variant = data.get("perm_star", {})
	if stars is Dictionary:
		for k in stars:
			b.perm_star[str(k)] = int(stars[k])
	return b
