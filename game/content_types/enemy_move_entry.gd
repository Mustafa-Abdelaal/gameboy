class_name EnemyMoveEntry
extends Resource
## One row of an enemy's move list: the move, how likely the AI is to pick it
## (relative weight) and whom it aims at.

enum TargetRule { RANDOM_HERO, LOWEST_HP_HERO }

@export var move: MoveData
@export var weight: float = 0.0
@export var target_rule: TargetRule = TargetRule.RANDOM_HERO
