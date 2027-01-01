class_name HeroCounter
extends Resource
## A hero's own pile of points (Navia's shrapnel, Rin's gems): `triggers` fill it, and moves with a `counter_cost` or
## `empties_counter` spend it. There is no most it can hold. The rules: BattleSim.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var triggers: Array[KitTrigger] = []
## Points at the start of each fight, and again after the hero is defeated.
@export var points_start: int = 0
