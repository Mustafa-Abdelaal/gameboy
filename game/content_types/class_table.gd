class_name ClassTable
extends Resource
## How hard each class hits each other class. The values live in content/balance/class_table.tres.

@export var id: StringName
## The defending classes, in the order of the numbers in every row.
@export var columns: Array[StringName] = []
## Attacking class -> one damage multiplier per entry of `columns`.
@export var rows: Dictionary = {}


## The damage multiplier of an `attacker` class hit on a `defender` class. No class means 1.0.
func multiplier(attacker: StringName, defender: StringName) -> float:
	var column := columns.find(defender)
	var row: PackedFloat32Array = rows.get(attacker, PackedFloat32Array())
	if column < 0 or column >= row.size():
		return 1.0
	return row[column]


## Problems: a table that does not cover every class both ways, unknown names, a multiplier of 0 or less.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for name in columns:
		if not Attributes.CLASSES.has(name):
			problems.append("class table: unknown class '%s' in columns" % name)
	for name in rows:
		if not Attributes.CLASSES.has(name):
			problems.append("class table: unknown class '%s' in rows" % name)
	for name in Attributes.CLASSES:
		if columns.count(name) != 1:
			problems.append("class table: columns must list '%s' exactly once" % name)
		var row: PackedFloat32Array = rows.get(name, PackedFloat32Array())
		if row.size() != columns.size():
			problems.append("class table: row '%s' has %d numbers, needs %d" % [name, row.size(), columns.size()])
		for value in row:
			if value <= 0.0:
				problems.append("class table: row '%s' has a multiplier of 0 or less" % name)
				break
	return problems
