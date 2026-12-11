class_name EnemyData
extends Resource
## An enemy type: stats, the skills its AI picks from, and its look.

@export var id: StringName
@export var display_name: String

@export_group("Stats")
@export var max_hp: int = 0
@export var attack: int = 0
@export var defense: int = 0
@export var speed: int = 0

@export_group("Skills and looks")
@export var skills: Array[SkillData] = []
@export var skin: SkinData
