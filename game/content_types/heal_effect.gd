class_name HealEffect
extends EffectData
## Restores HP equal to `multiplier` times either the caster's attack or the
## target's max HP (pick with `scale_with`). Never heals above max HP.

enum ScaleWith { CASTER_ATTACK, TARGET_MAX_HP }

@export var scale_with: ScaleWith = ScaleWith.CASTER_ATTACK
@export var multiplier: float = 0.0


func apply(ctx: EffectContext, target: Combatant) -> void:
	var base: float = ctx.caster.attack if scale_with == ScaleWith.CASTER_ATTACK else target.max_hp
	ctx.heal(target, base * multiplier)


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if multiplier <= 0:
		problems.append("heal multiplier must be above 0")
	return problems
