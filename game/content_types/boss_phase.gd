class_name BossPhase
extends Resource
## One phase of a boss fight. It starts, once, after the action that takes the boss to
## or under `hp_threshold` percent of its max HP (a big hit can start several in order).
## Every effect is optional; a phase must do at least one of them.

@export var display_name: String
## Percent of max HP (above 0, below 100; the validator checks). Phases of one boss go from high to low.
@export var hp_threshold: float = 0.0
## A new weighted move set for the rest of the fight. Empty = keep the current one.
@export var moves: Array[EnemyMoveEntry] = []
## Enemies called into empty enemy slots when the phase starts. `summon_count` in total,
## cycling through the list; slots that are not free are skipped.
@export var summons: Array[EnemyData] = []
@export var summon_count: int = 0
## Permanent stat changes for the rest of the fight (1.0 = no change).
@export var attack_mult: float = 1.0
@export var speed_mult: float = 1.0
@export var defense_mult: float = 1.0
## Applied once when the phase starts: share of max HP healed (0 = none) and a shield (null = none).
@export_range(0.0, 1.0) var heal_share: float = 0.0
@export var shield: ShieldEffect


func changes_stats() -> bool:
	return not (is_equal_approx(attack_mult, 1.0) and is_equal_approx(speed_mult, 1.0) and is_equal_approx(defense_mult, 1.0))
