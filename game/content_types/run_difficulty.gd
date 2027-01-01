class_name RunDifficulty
extends Resource
## One run length option (Short, Normal, Long). Lives inside content/run/run.tres.

@export var id: StringName
@export var display_name: String
## Total nodes on the map, boss included.
@export var node_count: int = 0
## Id of the difficulty that must have been won before this one opens (empty = always open).
@export var unlock_requires: StringName = &""
## Extra enemy strength along this run length, by stop (rows in rising order of from_stop). Empty = only the
## steady growth of RunConfig. Rows may be shared with the other lengths: changing a shared row changes them all.
@export var enemy_growth: Array[EnemyGrowthRow] = []


## The row that counts at a stop (1 = the first), or null when there is none.
func growth_row(stop: int) -> EnemyGrowthRow:
	var found: EnemyGrowthRow = null
	for row in enemy_growth:
		if row != null and row.from_stop <= stop:
			found = row
	return found
