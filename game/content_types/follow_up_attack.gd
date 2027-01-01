class_name FollowUpAttack
extends Resource
## An extra attack a front-row hero makes by itself: `triggers` fill its points, and at `points_needed` it
## fires straight after the action that filled them. Points above that are kept. The rules: BattleSim.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var triggers: Array[KitTrigger] = []
## Points at the start of each fight, and again after the hero is defeated.
@export var points_start: int = 0
@export var points_needed: int = 0
## A move of kind FOLLOW_UP: does damage, costs no energy and leaves skill points alone.
@export var move: MoveData
