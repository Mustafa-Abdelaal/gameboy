class_name EnemyData
extends Resource
## An enemy type: stats, the moves its AI picks from, and its look.

const SIZE_CLASSES: Array[StringName] = [&"normal", &"huge"]

@export var id: StringName
@export var display_name: String

@export_group("Stats")
@export var max_hp: int = 0
@export var attack: int = 0
@export var defense: int = 0
@export var speed: int = 0
## Taken off every hit after percentage defense. 0 or more.
@export var flat_damage_cut: int = 0
## Hit weight this enemy shrugs off (spec 06, animation only).
@export var poise: int = 0
## `huge` for bosses: animation rules can react to a huge attacker.
@export var size_class: StringName = &"normal"

@export_group("Attributes")
## Elements this enemy is weak to: only a hit of one of them takes a shield layer.
@export var weaknesses: Array[StringName] = []
## One of Attributes.CLASSES (empty = no class advantage either way).
@export var combat_class: StringName
## One of Attributes.COMBAT_TYPES (empty = none).
@export var combat_type: StringName

@export_group("Moves and looks")
@export var moves: Array[EnemyMoveEntry] = []
@export var skin: SkinData

@export_group("Boss")
## Phases that start as the HP falls (see BossPhase). Empty for normal enemies.
@export var phases: Array[BossPhase] = []

@export_group("Shield layers")
## Layers on the enemy at the start of its fight (0 = none). Each hit on a weakness removes one;
## when the last is gone it is broken (numbers in balance.tres, "Shield layers").
@export var shield_layers: int = 0
