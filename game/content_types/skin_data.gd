class_name SkinData
extends Resource
## How a character or enemy looks. Pure looks: a skin never changes stats.

@export var id: StringName
@export var display_name: String
## Color of the placeholder capsule until real models exist.
@export var placeholder_color: Color = Color.WHITE
## Optional 3D model scene. When empty the battle scene uses a capsule.
@export var model_scene: PackedScene
## Optional portrait for menus and the turn-order strip.
@export var portrait: Texture2D
