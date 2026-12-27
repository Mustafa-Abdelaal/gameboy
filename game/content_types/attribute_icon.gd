class_name AttributeIcon
extends Resource
## How one element, class or combat type is shown: its name, its colour and its picture.

## The id from Attributes (&"fire", &"saber", &"magical").
@export var id: StringName
@export var display_name: String
@export var colour: Color
## White shape on transparent, drawn in `colour`. Empty = the first letter in a diamond.
@export var icon: Texture2D
