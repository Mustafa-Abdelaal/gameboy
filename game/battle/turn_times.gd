class_name TurnTimes
extends RefCounted
## The action value behind every place in the turn list: how much waiting is left until that turn (0 = acting
## now, the lowest goes next). The simulation owns the numbers; this only reads them for display.


## One value per entry of `order` (from BattleSim.preview_turns: the unit acting now comes first). A unit's
## next turn is at its own action value, and each later one is a full wait further on. The unit acting now has
## already spent its value, so its next turn is one full wait away. A full wait of a back-row hero is
## `back_row_wait` times as long (BalanceConfig.assist_turn_delay_multiplier).
static func of(order: Array[Combatant], full_wait: float, back_row_wait: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var turns_before := {}
	for unit in order:
		var before: int = turns_before.get(unit, 0)
		turns_before[unit] = before + 1
		var first := 0.0 if unit == order[0] else unit.action_value
		var wait := full_wait * (back_row_wait if unit.in_back_row else 1.0) / unit.effective_speed()
		out.append(first + before * wait)
	return out
