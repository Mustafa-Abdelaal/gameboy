class_name EndlessPoolRow
extends Resource
## One row of the endless enemy pool: which enemy, from which wave on, how often.

@export var enemy: EnemyData
## First wave (1 = the first) in which this enemy can appear.
@export var first_wave: int = 0
## Relative chance among the enemies allowed in the wave. Above 0.
@export var weight: float = 0.0
