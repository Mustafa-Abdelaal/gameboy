class_name HealOverTimeEffect
extends StatusEffect
## Heals the holder at the start of each of its own turns: `share` of its max HP
## (0.05 = 5%) per tick, per stack. Never above max HP. May fire per hit.

@export_range(0.0, 1.0) var share: float = 0.0


func validate() -> PackedStringArray:
	var problems := super.validate()
	if share <= 0:
		problems.append("heal over time share must be above 0")
	return problems
