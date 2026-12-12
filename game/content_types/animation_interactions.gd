class_name AnimationInteractions
extends Resource
## Rules that involve two characters, in the hand-edited file content/animation_map/interactions.tres.
## `pair_idles`: pairs that share an idle (spec 06 part C, piece 3).
## `rules`: kill callbacks (piece 4, not read yet).

@export var id: StringName = &"interactions"
@export var pair_idles: Array[PairIdle] = []
@export var rules: Array[AnimationRule] = []


## Problem strings: bad entries and the same pair listed twice (in either order).
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var seen := {}
	for pair in pair_idles:
		if pair == null:
			problems.append("has an empty pair idle slot")
			continue
		problems.append_array(pair.validate())
		var ids := [String(pair.character_a), String(pair.character_b)]
		ids.sort()
		var key := "|".join(ids)
		if seen.has(key):
			problems.append("pair idle %s + %s is listed twice" % [pair.character_a, pair.character_b])
		seen[key] = true
	return problems
