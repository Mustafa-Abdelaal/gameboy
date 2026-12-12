class_name SkillPointsEffect
extends EffectData
## Gives the squad `amount` skill points (the shared pool, capped at the maximum).
## Meant for support skills; fires once per move.

@export var amount: int = 0


func _init() -> void:
	target = Target.CASTER
	timing = Timing.ONCE


func apply(ctx: EffectContext, _hit_index: int) -> void:
	ctx.give_skill_points(amount)


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if amount <= 0:
		problems.append("skill points amount must be above 0")
	return problems
