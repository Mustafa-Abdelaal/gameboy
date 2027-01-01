class_name EnemyMoveEntry
extends Resource
## One row of an enemy's move list: the move, how likely the AI is to pick it
## (relative weight) and whom it aims at.

enum TargetRule { RANDOM_HERO, LOWEST_HP_HERO }

@export var move: MoveData
@export var weight: float = 0.0
@export var target_rule: TargetRule = TargetRule.RANDOM_HERO

@export_group("Telegraphed attack")
## True: when the AI picks this move the enemy does not attack that turn. It marks a front-row
## hero and fires the move at them on its next turn (after `delay_turns` of its own turns),
## unless damage to it reaches `break_threshold` first. The move picks one opponent, or nobody
## when it hits all of them (then no hero is marked).
@export var telegraphed: bool = false
## Share of the enemy's max HP (0 to 1) that breaks the charge when dealt before it fires.
@export_range(0.0, 1.0) var break_threshold: float = 0.0
## Own turns from the telegraph to the attack (1 = the next turn).
@export var delay_turns: int = 1
