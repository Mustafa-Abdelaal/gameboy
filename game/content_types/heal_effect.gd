class_name HealEffect
extends EffectData
## Restores HP equal to `multiplier` times one stat: the caster's attack, max HP or
## defense, or the target's max HP (pick with `scale_with`). Never heals above max HP. Each
## target gets the full amount. Usually set to fire once per move (timing = ONCE in the file).

## The stat an effect grows from; heals, shields, damage and damage over time all use this list.
## Files save the position number: add new ones at the end only.
enum ScaleWith { CASTER_ATTACK, TARGET_MAX_HP, CASTER_MAX_HP, CASTER_DEFENSE }

@export var scale_with: ScaleWith = ScaleWith.CASTER_ATTACK
@export var multiplier: float = 0.0


## The stat that `scale` names, as it is right now (statuses and support buffs counted).
static func base_of(scale: ScaleWith, caster: Combatant, target: Combatant) -> float:
	match scale:
		ScaleWith.TARGET_MAX_HP:
			return target.max_hp
		ScaleWith.CASTER_MAX_HP:
			return caster.max_hp
		ScaleWith.CASTER_DEFENSE:
			return caster.effective_defense()
	return caster.effective_attack()


func apply(ctx: EffectContext, _hit_index: int) -> void:
	for t in ctx.targets_for(self):
		ctx.heal(t, base_of(scale_with, ctx.caster, t) * multiplier)


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if multiplier <= 0:
		problems.append("heal multiplier must be above 0")
	return problems
