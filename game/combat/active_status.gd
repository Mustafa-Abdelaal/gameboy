class_name ActiveStatus
extends RefCounted
## A status currently on one Combatant (see StatusEffect for the data it came from).

var effect: StatusEffect
var stacks: int = 1
## Own turns left, counted down at the end of each of the holder's turns.
var turns_left: int
## Damage over time: one tick's worth per stack. Shield: the pool left. Else 0.
var amount: float = 0.0
## Who applied it (damage over time ticks are credited to them).
var caster: Combatant
## BattleSim.turn_number when it was last applied; that turn does not count down.
var applied_turn: int = 0
## BattleSim.turn_number when it ticked for a turn the holder has not finished yet, else -1. An ultimate can push
## that turn back; the status then does not tick a second time when the turn arrives.
var ticked_turn: int = -1
## True for a weapon effect: lasts the whole fight, never counts down.
var permanent := false


func _init(status_effect: StatusEffect, applied_by: Combatant, turn: int) -> void:
	effect = status_effect
	caster = applied_by
	stacks = 1
	turns_left = status_effect.duration
	applied_turn = turn


func display_name() -> String:
	return effect.label()


func is_good() -> bool:
	return effect.good


## The shield pool left (0 for other statuses).
func shield_pool() -> int:
	return roundi(amount) if effect is ShieldEffect else 0


## Damage per tick over all stacks (0 for other statuses).
func tick_damage() -> int:
	return roundi(amount * stacks) if effect is DamageOverTimeEffect else 0


## A plain dictionary for the UI: name, good, stacks, turns_left, shield, kind.
func to_info() -> Dictionary:
	return {
		"id": effect.id, "name": display_name(), "good": is_good(), "stacks": stacks,
		"turns_left": turns_left, "permanent": permanent, "shield": shield_pool(), "tick": tick_damage(),
		"kind": ContentRegistry.type_name_of(effect),
	}
