class_name StatChangeEffect
extends StatusEffect
## Attack, defense or speed up or down, as a share of the BASE stat. `share` is signed:
## 0.2 = +20%, -0.2 = -20%. Shares from different statuses on the same stat add up;
## each stack counts once more. Speed changes the holder's turn order at once (see Combatant.rescale_wait). May fire per hit.

enum Stat { ATTACK, DEFENSE, SPEED }

@export var stat: Stat = Stat.ATTACK
@export var share: float = 0.0


func scaled(factor: float) -> StatusEffect:
	var copy := duplicate() as StatChangeEffect
	copy.share = share * factor
	return copy


func validate() -> PackedStringArray:
	var problems := super.validate()
	if share == 0.0:
		problems.append("stat change share must not be 0")
	if stat == Stat.SPEED and share <= -1.0:
		problems.append("a speed change must stay above -100%")
	return problems
