class_name ShieldEffect
extends StatusEffect
## A pool of absorb points that soaks damage before HP (after defense and the flat
## cut). Size: `multiplier` times the caster's attack or the target's max HP. A
## second shield keeps the larger pool and resets the timer. Once per move only.

@export var scale_with: HealEffect.ScaleWith = HealEffect.ScaleWith.CASTER_ATTACK
@export var multiplier: float = 0.0


func amount_for(ctx: EffectContext, target: Combatant) -> float:
	var base: float = ctx.caster.effective_attack() if scale_with == HealEffect.ScaleWith.CASTER_ATTACK else target.max_hp
	return base * multiplier


func scaled(factor: float) -> StatusEffect:
	var copy := duplicate() as ShieldEffect
	copy.multiplier = multiplier * factor
	return copy


func innate_amount(unit: Combatant) -> float:
	var base: float = unit.effective_attack() if scale_with == HealEffect.ScaleWith.CASTER_ATTACK else unit.max_hp
	return base * multiplier


func matches(active: ActiveStatus) -> bool:
	return active.effect is ShieldEffect


func refresh(active: ActiveStatus, amount: float, turn: int) -> void:
	if amount > active.amount:
		active.amount = amount
		active.effect = self
	active.turns_left = duration
	active.applied_turn = turn


func validate() -> PackedStringArray:
	var problems := super.validate()
	if multiplier <= 0:
		problems.append("shield multiplier must be above 0")
	return problems
