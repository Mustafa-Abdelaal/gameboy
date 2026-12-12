class_name HitTierBands
extends Resource
## Cuts hit weight into named tiers. A hit's weight is the move's impact minus the
## target's poise; its tier is the highest band whose minimum it reaches (the
## first tier when it reaches none). Names and minimums are parallel lists, lowest tier first.

@export var id: StringName = &"hit_tiers"
@export var tier_names: Array[StringName] = []
@export var min_weights: Array[int] = []


## The tier index (0 = lowest) for a net hit weight.
func tier_of(net_weight: int) -> int:
	var tier := 0
	for i in min_weights.size():
		if net_weight >= min_weights[i]:
			tier = i
	return tier


func tier_name(index: int) -> StringName:
	return tier_names[index] if index >= 0 and index < tier_names.size() else &""


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if tier_names.is_empty():
		out.append("has no tiers")
	if tier_names.size() != min_weights.size():
		out.append("tier_names and min_weights must be the same length")
		return out
	for i in range(1, min_weights.size()):
		if min_weights[i] <= min_weights[i - 1]:
			out.append("min_weights must rise from one tier to the next")
			break
	return out
