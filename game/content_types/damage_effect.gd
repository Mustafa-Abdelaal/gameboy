class_name DamageEffect
extends EffectData
## Deals damage equal to the caster's attack (or max HP or defense, pick with `scale_with`)
## times `multiplier` to each target, split over `hit_count` hits. `multiplier` is the TOTAL for one target over
## the whole move. Empty `hit_weights` means equal hits; otherwise the number
## of hits is the length of the list and each hit gets its weight's share.

@export var scale_with: HealEffect.ScaleWith = HealEffect.ScaleWith.CASTER_ATTACK
@export var multiplier: float = 0.0
@export var hits: int = 1
@export var hit_weights: Array[float] = []
## Whether these hits can be critical hits.
@export var can_crit: bool = true


func hit_count() -> int:
	return hit_weights.size() if not hit_weights.is_empty() else hits


func apply(ctx: EffectContext, hit_index: int) -> void:
	if hit_index >= hit_count():
		return
	var share := 1.0 / hit_count()
	if not hit_weights.is_empty():
		var total := 0.0
		for w in hit_weights:
			total += w
		share = hit_weights[hit_index] / total
	for t in ctx.targets_for(self):
		ctx.deal_damage(t, HealEffect.base_of(scale_with, ctx.caster, t) * multiplier * share, can_crit, hit_index)


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if multiplier <= 0:
		problems.append("damage multiplier must be above 0")
	if scale_with == HealEffect.ScaleWith.TARGET_MAX_HP:
		problems.append("damage must not grow from the target's max HP")
	if hit_count() <= 0:
		problems.append("damage hits must be at least 1")
	for w in hit_weights:
		if w <= 0:
			problems.append("hit weights must all be above 0")
			break
	if timing != Timing.PER_HIT:
		problems.append("damage must fire per hit")
	return problems
