class_name AnimationResolver
extends RefCounted
## Chooses a clip name from an AnimationMap. Plain class, no nodes.
##
## The context is a Dictionary; keys it lacks make the conditions that need them fail:
##   &"move_id"        StringName of the move used or the hit by
##   &"move_kind"      StringName: basic, light, heavy, ultimate, signature, assist, support
##   &"delivery"       StringName: melee, projectile, area, magic
##   &"hit_tier"       int tier index (see tier_for)
##   &"attacker_size"  StringName: normal, huge
##   &"attacker_id"    StringName of the attacking character or enemy
##   &"holder_id"      StringName of the unit the animation plays on
##   &"weapon_class"   StringName of the weapon class the holder carries (missing = none)
##   &"weapon_id"      StringName of the weapon the holder carries (missing = none)
##   The view adds the weapon keys itself (only the battle scene knows the weapon).

## The first matching rule's clip in `slot`, or an empty name when there is no map,
## no rule or no match. The caller then falls back to the skin fields and aliases.
static func resolve(map: AnimationMap, slot: StringName, context: Dictionary = {}) -> StringName:
	if map == null:
		return &""
	for rule in map.rules:
		if rule != null and rule.slot == slot and rule.matches(context):
			return rule.clip
	return &""


## Pair idles: the holder's clip of the first pair that names the holder when the other member
## is in `present_ids` (the characters on the field and alive), else an empty name.
static func pair_idle_clip(interactions: AnimationInteractions, holder_id: StringName, present_ids: Array) -> StringName:
	if interactions == null:
		return &""
	for pair in interactions.pair_idles:
		if pair == null:
			continue
		if pair.character_a == holder_id and present_ids.has(pair.character_b):
			return pair.clip_a
		if pair.character_b == holder_id and present_ids.has(pair.character_a):
			return pair.clip_b
	return &""


## Kill callbacks: the clip of the first callback matching the killer, the victim (empty in the
## callback = any) and the move (empty = any), else an empty name.
static func kill_callback_clip(interactions: AnimationInteractions, killer_id: StringName, victim_id: StringName, move_id: StringName) -> StringName:
	if interactions == null:
		return &""
	for cb in interactions.kill_callbacks:
		if cb == null or cb.killer != killer_id:
			continue
		if not cb.victim.is_empty() and cb.victim != victim_id:
			continue
		if not cb.move_id.is_empty() and cb.move_id != move_id:
			continue
		return cb.clip
	return &""


## Hit tier index for a move's impact against a target's poise.
static func tier_for(impact: int, poise: int, bands: HitTierBands) -> int:
	if bands == null:
		return 0
	return bands.tier_of(impact - poise)


## The slot a move plays in when it is used, from its kind.
static func slot_for_kind(kind: MoveData.Kind) -> StringName:
	match kind:
		MoveData.Kind.BASIC: return &"basic"
		MoveData.Kind.LIGHT: return &"light"
		MoveData.Kind.HEAVY: return &"heavy"
		MoveData.Kind.ULTIMATE: return &"ultimate"
		MoveData.Kind.SIGNATURE: return &"signature"
		MoveData.Kind.ASSIST: return &"assist"
		MoveData.Kind.SUPPORT: return &"support"
	return &""


## The context for a damage or defeat event: what hit, how, how hard, and who attacked.
static func event_context(ev: BattleEvent) -> Dictionary:
	var ctx := {
		&"delivery": MoveData.DELIVERY_NAMES[ev.delivery],
		&"hit_tier": ev.hit_tier,
		&"attacker_size": ev.attacker_size,
	}
	if ev.move != null:
		ctx[&"move_id"] = ev.move.id
		ctx[&"move_kind"] = slot_for_kind(ev.move.kind)
	if ev.source != null and ev.source.data != null:
		ctx[&"attacker_id"] = ev.source.data.get("id")
	return ctx
