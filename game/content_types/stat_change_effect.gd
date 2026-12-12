class_name StatChangeEffect
extends StatusEffect
## Attack or defense up or down, as a share of the BASE stat. `share` is signed:
## 0.2 = +20%, -0.2 = -20%. Shares from different statuses on the same stat add up;
## each stack counts once more. May fire per hit.

enum Stat { ATTACK, DEFENSE }

@export var stat: Stat = Stat.ATTACK
@export var share: float = 0.0


func validate() -> PackedStringArray:
	var problems := super.validate()
	if share == 0.0:
		problems.append("stat change share must not be 0")
	return problems
