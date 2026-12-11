class_name EffectData
extends Resource
## One thing a skill does to one target (deal damage, heal, ...).
##
## To add a new kind of effect (a buff, a shield, damage over time), make a new
## subclass that overrides apply() and validate(), then list it in a skill's
## effects array. Existing skills and the battle code don't change.


## Applies the effect to one target. `ctx` knows the caster, the skill, the
## balance numbers and the random number generator, and it records the events.
func apply(_ctx: EffectContext, _target: Combatant) -> void:
	pass


## Returns a list of problems with this effect's data, empty when it is fine.
## The content validator calls this for every effect of every skill.
func validate() -> PackedStringArray:
	return PackedStringArray()
