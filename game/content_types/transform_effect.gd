class_name TransformEffect
extends EffectData
## Switches the caster to its changed moves (CharacterData.changed_*) for the rest of the battle. It is not
## a status: it survives swaps, waves, defeat and revive, and a second one does nothing.


func _init() -> void:
	target = Target.CASTER
	timing = Timing.ONCE


func apply(ctx: EffectContext, _hit_index: int) -> void:
	ctx.transform(ctx.caster)


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if target != Target.CASTER or timing != Timing.ONCE:
		problems.append("a transform can only be on the caster, once")
	return problems
