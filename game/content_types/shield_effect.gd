class_name ShieldEffect
extends StatusEffect
## A pool of absorb points that soaks damage before HP (after defense and the flat
## cut). Size: `multiplier` times the caster's attack or the target's max HP.
## Shields are told apart by status id: shields with different ids stand side by side, the same one again keeps
## the larger pool and resets the timer. Damage eats them oldest first (a refreshed one keeps its place).
## Once per move only.

@export var scale_with: HealEffect.ScaleWith = HealEffect.ScaleWith.CASTER_ATTACK
@export var multiplier: float = 0.0
## While this shield lasts, damage taken is lowered by this share (0.2 = 20% less), just before the shields
## soak it. Several do not add up: the largest counts.
@export var damage_reduction: float = 0.0
## Look only: the thin mark its holder shows while it lasts. Empty = the shared bubble.
@export var mark: ShieldMarkLook


func amount_for(ctx: EffectContext, target: Combatant) -> float:
	var base: float = ctx.caster.effective_attack() if scale_with == HealEffect.ScaleWith.CASTER_ATTACK else target.max_hp
	return base * multiplier


func scaled(factor: float) -> StatusEffect:
	var copy := duplicate() as ShieldEffect
	copy.multiplier = multiplier * factor
	return copy


func innate_amount(unit: Combatant) -> float:
	var base: float = unit.effective_attack() if scale_with == HealEffect.ScaleWith.CASTER_ATTACK else unit.max_hp
	return base * multiplier


func matches(active: ActiveStatus) -> bool:
	return active.effect is ShieldEffect and active.effect.id == id


func refresh(active: ActiveStatus, amount: float, turn: int) -> void:
	if amount > active.amount:
		active.amount = amount
		active.effect = self
	active.turns_left = duration
	active.applied_turn = turn


func validate() -> PackedStringArray:
	var problems := super.validate()
	if multiplier <= 0:
		problems.append("shield multiplier must be above 0")
	if damage_reduction < 0 or damage_reduction >= 1:
		problems.append("shield damage_reduction must be from 0 to below 1")
	if mark != null:
		problems.append_array(mark.validate())
	return problems
