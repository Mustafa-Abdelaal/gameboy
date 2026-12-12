class_name HealFromDamageEffect
extends EffectData
## Heals each target for `share` of the damage dealt by the current hit
## (all damage effects of the move together, overkill counted in full).
## Must come after the damage effect in the move's list. A 0 hit heals nothing.

@export var share: float = 0.0


func apply(ctx: EffectContext, _hit_index: int) -> void:
	var amount := ctx.hit_damage * share
	if amount <= 0:
		return
	for t in ctx.targets_for(self):
		ctx.heal(t, amount)


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if share <= 0:
		problems.append("heal share must be above 0")
	if timing != Timing.PER_HIT:
		problems.append("heal from damage must fire per hit")
	return problems
