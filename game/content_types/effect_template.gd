class_name EffectTemplate
extends Resource
## One effect inside a MoveTemplate, with its number given as a min/max range.
## tools/make_character.gd rolls the number once and bakes it into a real effect
## (DamageEffect, HealEffect, SkillPointsEffect or SupportBuff) in the character's move file.

enum Kind { DAMAGE, HEAL, SKILL_POINTS, SUPPORT_BUFF }

@export var kind: Kind = Kind.DAMAGE
@export var target: EffectData.Target = EffectData.Target.PICKED
@export var timing: EffectData.Timing = EffectData.Timing.PER_HIT
## DAMAGE: total multiplier over all hits. HEAL: heal multiplier. SUPPORT_BUFF: share of the base stat.
@export var value_min: float = 0.0
@export var value_max: float = 0.0
## SKILL_POINTS: the amount, as a whole number range.
@export var amount_min: int = 0
@export var amount_max: int = 0
## DAMAGE only: the number of hits, and optional relative weights (then the count is their number).
@export var hits: int = 1
@export var hit_weights: Array[float] = []
## HEAL only: what the multiplier scales with.
@export var heal_scale_with: HealEffect.ScaleWith = HealEffect.ScaleWith.CASTER_ATTACK
## SUPPORT_BUFF only: which base stat gets the share.
@export var buff_stat: SupportBuff.Stat = SupportBuff.Stat.ATTACK


func hit_count() -> int:
	return hit_weights.size() if not hit_weights.is_empty() else hits


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if value_min > value_max:
		problems.append("value_min is above value_max")
	if amount_min > amount_max:
		problems.append("amount_min is above amount_max")
	match kind:
		Kind.DAMAGE:
			if value_min <= 0:
				problems.append("damage multiplier must be above 0")
			if hit_count() < 1:
				problems.append("damage needs at least 1 hit")
			for w in hit_weights:
				if w <= 0:
					problems.append("hit weights must all be above 0")
					break
			if timing != EffectData.Timing.PER_HIT:
				problems.append("damage must fire per hit")
		Kind.HEAL, Kind.SUPPORT_BUFF:
			if value_min <= 0:
				problems.append("heal or buff value must be above 0")
		Kind.SKILL_POINTS:
			if amount_min <= 0:
				problems.append("skill points amount must be above 0")
	return problems
