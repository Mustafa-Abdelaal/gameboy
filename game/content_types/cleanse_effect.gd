class_name CleanseEffect
extends EffectData
## Removes bad statuses (debuffs) from each target, oldest first. `count` is how many
## it removes at most; 0 = all of them. Fires once per move.

## Text that floats up when something was cleansed. Falls back to "Cleanse".
@export var pop_text: String
@export var count: int = 0


func _init() -> void:
	timing = Timing.ONCE


func apply(ctx: EffectContext, _hit_index: int) -> void:
	for t in ctx.targets_for(self):
		ctx.cleanse(t, self)


func label() -> String:
	return pop_text if not pop_text.is_empty() else "Cleanse"


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if count < 0:
		problems.append("cleanse count must not be negative (0 = all)")
	return problems
