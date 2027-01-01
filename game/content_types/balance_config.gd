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

## After a back-row character's own turn (light and heavy in turn, played by the computer), its next wait is
## the normal wait times this. 1.0 = the back row acts exactly as often as the front row.
@export var assist_turn_delay_multiplier: float = 1.0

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

@export_group("Floors")
## Statuses stack without a limit; these only keep a fighter from being frozen or made harmless. However many
## slows it carries, its speed never drops below this share of its own base speed (0.1 = a tenth).
@export_range(0.0, 1.0) var lowest_speed_share: float = 0.0
## The same for damage: its attack never drops below this share of its base attack, and a shield's damage
## reduction always lets at least this share of a hit through. The "damage dealt" and "damage taken" multipliers of statuses
## never drop below it either.
@export_range(0.0, 1.0) var lowest_damage_share: float = 0.0

@export_group("Support zone")
## The content check warns when the support buffs on one stat add up to more than this
## (0.5 = +50% of the base stat). A guideline, not a limit.
@export var support_buff_warn_total: float = 0.0

@export_group("Energy")
## Energy a unit gains for every hit it takes (a five-hit move gives five lots).
@export var energy_on_hit_taken: int = 0

@export_group("Battle limits")
## Most enemies on the field at once; the rest wait in a queue.
@export var enemy_field_size: int = 0
## Most actions waiting in the action queue; a guard against endless loops.
@export var action_queue_max: int = 0

@export_group("Follow-up turn")
## Extra turns a hero gets when its own hit breaks a boss charge (docs/adr/0006). 0 = off.
@export var follow_up_turns_per_break: int = 0
## Most follow-up turns in a row (a follow-up that breaks again only chains while below this).
@export var follow_up_chain_limit: int = 0

@export_group("Shield layers")
## An enemy with shield layers (EnemyData.shield_layers) loses one per hit on a weakness.
## While it has layers, every hit is multiplied by this (1.0 = no reduction).
@export var layer_damage_multiplier: float = 1.0
## When the last layer goes the enemy is broken: its next turn is pushed back by `break_delay`
## and it takes this multiplier on every hit until that turn starts. Then its layers refill.
@export var break_damage_multiplier: float = 1.0
## Share of the enemy's normal wait added when it breaks (0.25 = a quarter).
@export var break_delay: float = 0.0

@export_group("Attributes")
## Class advantages and disadvantages.
@export var class_table: ClassTable
## Damage multiplier when the attacker's combat type differs from the target's.
@export var combat_type_bonus: float = 1.0
## Tag id -> display name: every tag a hero may carry.
@export var tags: Dictionary = {}
