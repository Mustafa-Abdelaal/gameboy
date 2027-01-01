class_name DamageOverTimeEffect
extends StatusEffect
## Hurts the affected character at the start of each of their own turns. One tick
## is the caster's attack at the moment of applying times `multiplier` and the caster's
## "deals more damage" bonus of that moment; each stack adds one tick. The holder's "takes
## more damage" counts at every tick (BattleSim). Ignores defense and the flat damage cut, never crits. May fire per hit.

@export var multiplier: float = 0.0


func amount_for(ctx: EffectContext, _target: Combatant) -> float:
	return ctx.caster.effective_attack() * multiplier * ctx.caster.damage_dealt_multiplier()


func validate() -> PackedStringArray:
	var problems := super.validate()
	if multiplier <= 0:
		problems.append("damage over time multiplier must be above 0")
	return problems
