class_name BalanceConfig
extends Resource
## Global combat tuning. The values live in content/balance/balance.tres.
## Nothing here has a real default: a missing value shows up as 0 and the
## content validator complains.

@export var id: StringName

@export_group("Skill points")
## Most skill points the party can hold at once.
@export var skill_point_max: int = 0
## Skill points the party has when a battle starts.
@export var skill_point_start: int = 0

@export_group("Turn order")
## Each unit's action value is action_value_base / speed. The lowest acts next,
## then resets to that value.
@export var action_value_base: float = 0.0

@export_group("Damage")
## Damage after defense = raw * (1 - defense / (defense + defense_constant)).
## A bigger constant makes defense weaker.
@export var defense_constant: float = 0.0
## Chance from 0 to 1 that a hit is a critical hit.
@export_range(0.0, 1.0) var base_crit_chance: float = 0.0
## Critical hits multiply the raw damage by this.
@export var base_crit_multiplier: float = 1.0
## No hit does less than this.
@export var minimum_damage: int = 0

@export_group("Energy")
## Energy a unit gains each time it takes a hit.
@export var energy_on_hit_taken: int = 0
