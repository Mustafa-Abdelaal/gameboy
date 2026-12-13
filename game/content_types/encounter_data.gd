class_name EncounterData
extends Resource
## One fight: the enemies the party faces, in battle-position order.

@export var id: StringName
@export var display_name: String
## The same enemy can appear more than once.
@export var enemies: Array[EnemyData] = []
## Optional: the stage to show (presentation only). Empty = the run's or endless list decides.
@export var stage: StageData
