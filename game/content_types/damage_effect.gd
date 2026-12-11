class_name DamageEffect
extends EffectData
## Deals damage equal to the caster's attack times `multiplier`, before
## defense and critical hits.

@export var multiplier: float = 0.0
## Whether this damage can be a critical hit.
@export var can_crit: bool = true


func apply(ctx: EffectContext, target: Combatant) -> void:
	ctx.deal_damage(target, ctx.caster.attack * multiplier, can_crit)


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if multiplier <= 0:
		problems.append("damage multiplier must be above 0")
	return problems
