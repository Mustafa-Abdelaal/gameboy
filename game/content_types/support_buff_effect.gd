class_name SupportBuff
extends EffectData
## A permanent support buff: `share` of the BASE attack, defense or max HP, for
## every front-row and back-row hero, for as long as the supporter stands in the
## support zone. Not a status (no timer, never cleared, nothing removes it).
## Adds up with statuses and other support buffs on the same base stat.
## Only used in the effects of a support skill that does not charge (docs/adr/0004).
## It does nothing when a move plays: BattleSim reads it when the fight is set up.

enum Stat { ATTACK, DEFENSE, MAX_HP }

@export var stat: Stat = Stat.ATTACK
## 0.1 = +10% of the base stat.
@export var share: float = 0.0


func _init() -> void:
	target = Target.CASTER
	timing = Timing.ONCE


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if share <= 0.0:
		problems.append("support buff share must be above 0")
	return problems
