class_name BattleEvent
extends RefCounted
## Something that happened in a battle. The sim returns lists of these; the
## battle scene plays them back in order. Which fields are set depends on type:
##
## TURN_STARTED          source = unit whose turn it is
## ACTION_USED           source = user, skill, targets = everyone it affects
## DAMAGE_DEALT          source = attacker, target, amount, is_crit, value = target HP after
## HEALED                source = healer, target, amount (HP actually restored), value = HP after
## UNIT_DEFEATED         source = attacker, target = defeated unit
## SKILL_POINTS_CHANGED  amount = change, value = new total
## ENERGY_CHANGED        target = unit, amount = change, value = new energy
## BATTLE_ENDED          outcome
## TURN_SKIPPED          source = unit that had no usable action and lost its turn

enum Type {
	TURN_STARTED,
	ACTION_USED,
	DAMAGE_DEALT,
	HEALED,
	UNIT_DEFEATED,
	SKILL_POINTS_CHANGED,
	ENERGY_CHANGED,
	BATTLE_ENDED,
	TURN_SKIPPED,
}

var type: Type
var source: Combatant
var target: Combatant
var targets: Array[Combatant] = []
var skill: SkillData
var amount: int
var value: int
var is_crit: bool
var outcome: BattleSim.Outcome = BattleSim.Outcome.ONGOING


func _init(event_type: Type) -> void:
	type = event_type


## One line of text, for logs and for comparing two battles in tests.
func describe() -> String:
	var parts: PackedStringArray = [Type.keys()[type]]
	if source != null:
		parts.append("src=" + source.key)
	if target != null:
		parts.append("tgt=" + target.key)
	if not targets.is_empty():
		var keys := PackedStringArray()
		for t in targets:
			keys.append(t.key)
		parts.append("tgts=" + ",".join(keys))
	if skill != null:
		parts.append("skill=" + String(skill.id))
	match type:
		Type.DAMAGE_DEALT, Type.HEALED, Type.SKILL_POINTS_CHANGED, Type.ENERGY_CHANGED:
			parts.append("amount=%d value=%d" % [amount, value])
	if is_crit:
		parts.append("crit")
	if type == Type.BATTLE_ENDED:
		parts.append(BattleSim.Outcome.keys()[outcome])
	return " ".join(parts)
