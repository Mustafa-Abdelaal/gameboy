class_name StatusEffect
extends EffectData
## Base of the status effects (docs/adr/0002, ticket 11): an effect that puts a
## timed status on each target. The four subclasses are StatChangeEffect,
## DamageOverTimeEffect, ShieldEffect and TauntEffect. A status file in
## content/statuses/ is one of these, and moves point at it.
##
## Fires once per move by default. Per-hit statuses (stat change and damage over
## time only) need the hit to deal more than 0 to that target. A once-per-move
## status with `needs_damage` lands only if some hit of the move dealt more than 0 to it.

@export var id: StringName
@export var display_name: String
## Short text on the chip over the character ("ATK+", "DOT"). Falls back to the name.
@export var short_label: String
## Text that pops up when it lands ("Bleed"). Falls back to the name.
@export var pop_text: String
## Marks the status as a buff (true) or a debuff (false), for icons and later cleanses.
@export var good: bool = true
## Lasts this many of the affected character's own turns (counted at the end of each).
@export var duration: int = 0
## 1 = applying again only resets the timer. More = one stack per application, up to this many. 0 = one stack per
## application without a limit.
@export var max_stacks: int = 1
## Once-per-move statuses only: land only if a hit of the move dealt damage to the target.
@export var needs_damage: bool = false


func _init() -> void:
	timing = Timing.ONCE


func apply(ctx: EffectContext, _hit_index: int) -> void:
	for t in ctx.targets_for(self):
		if ctx.status_may_land(self, t):
			ctx.apply_status(t, self)


## The size stored on the status when applied: damage per tick per stack, or the shield pool.
func amount_for(_ctx: EffectContext, _target: Combatant) -> float:
	return 0.0


## True when `active` is the same status as this one (so applying again refreshes it).
func matches(active: ActiveStatus) -> bool:
	return active.effect == self


## Applying again to a unit that already has it: one more stack (up to max) and a fresh timer.
func refresh(active: ActiveStatus, amount: float, turn: int) -> void:
	active.stacks = active.stacks + 1 if max_stacks == 0 else mini(active.stacks + 1, max_stacks)
	active.amount = amount
	active.turns_left = duration
	active.applied_turn = turn


## A copy of this status with its strength multiplied (weapon ranks). Statuses that cannot scale
## return themselves.
func scaled(_factor: float) -> StatusEffect:
	return self


## The size a permanent weapon status starts with on `unit` (shield pool; 0 for others).
func innate_amount(_unit: Combatant) -> float:
	return 0.0


func chip_text() -> String:
	return short_label if not short_label.is_empty() else label()


func pop_label() -> String:
	return pop_text if not pop_text.is_empty() else label()


func label() -> String:
	return display_name if not display_name.is_empty() else String(id)


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if duration < 1:
		problems.append("status duration must be at least 1 turn")
	if max_stacks < 0:
		problems.append("status max_stacks must be 0 (no limit) or more")
	return problems
