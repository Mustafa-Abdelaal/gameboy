class_name EnergyEffect
extends EffectData
## Gives each target `amount` energy (usually once per move).

@export var amount: int = 0


func apply(ctx: EffectContext, _hit_index: int) -> void:
	for t in ctx.targets_for(self):
		ctx.change_energy(t, amount)


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if amount <= 0:
		problems.append("energy amount must be above 0")
	return problems
