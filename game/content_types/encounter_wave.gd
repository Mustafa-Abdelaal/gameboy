class_name EncounterWave
extends Resource
## One wave of an EncounterData: the enemies that fight in it, in battle-position order.

## The same enemy can appear more than once.
@export var enemies: Array[EnemyData] = []
## True for a boss wave: the wave notice says so and the wave label shows "(boss)".
@export var is_boss := false
