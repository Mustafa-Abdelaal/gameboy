class_name SkillData
extends Resource
## One action a character or enemy can take: a basic attack, a skill or an
## ultimate. Costs and gains are data; what it does is its list of effects.

enum Kind { BASIC, SKILL, ULTIMATE }
enum TargetRule { SINGLE_ENEMY, ALL_ENEMIES, SELF, SINGLE_ALLY, ALL_ALLIES }

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var kind: Kind = Kind.BASIC
## Change to the party's shared skill points when used: positive gains,
## negative spends (and the skill can't be used without enough).
## Ignored for enemies.
@export var skill_point_change: int = 0
## Energy the user gains after using it.
@export var energy_gain: int = 0
## Energy needed to use it, spent on use (for ultimates).
@export var energy_cost: int = 0
@export var target_rule: TargetRule = TargetRule.SINGLE_ENEMY
## Applied in order to every target.
@export var effects: Array[EffectData] = []


func targets_opponents() -> bool:
	return target_rule == TargetRule.SINGLE_ENEMY or target_rule == TargetRule.ALL_ENEMIES


## True when the player picks one target; false when it hits everyone on a side or the user.
func needs_target_choice() -> bool:
	return target_rule == TargetRule.SINGLE_ENEMY or target_rule == TargetRule.SINGLE_ALLY
