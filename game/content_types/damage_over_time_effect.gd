class_name DamageOverTimeEffect
extends StatusEffect
## Hurts the affected character at the start of each of their own turns. One tick
## is the caster's attack (or max HP or defense, pick with `scale_with`) at the moment of
## applying times `multiplier` and the caster's
## "deals more damage" bonus of that moment; each stack adds one tick. The holder's "takes
## more damage" counts at every tick (BattleSim). Ignores defense and the flat damage cut, never crits. May fire per hit.

@export var scale_with: HealEffect.ScaleWith = HealEffect.ScaleWith.CASTER_ATTACK
@export var multiplier: float = 0.0


func amount_for(ctx: EffectContext, target: Combatant) -> float:
	return HealEffect.base_of(scale_with, ctx.caster, target) * multiplier * ctx.caster.damage_dealt_multiplier()


func validate() -> PackedStringArray:
	var problems := super.validate()
	if multiplier <= 0:
		problems.append("damage over time multiplier must be above 0")
	if scale_with == HealEffect.ScaleWith.TARGET_MAX_HP:
		problems.append("damage over time must not grow from the target's max HP")
	return problems
