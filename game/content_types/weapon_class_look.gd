class_name WeaponClassLook
extends Resource
## How the placeholder weapon of one weapon class looks in a hero's hand (spec 05): a few simple
## shapes in the class color. Looks only; real weapon models come later.

enum Shape { BOX, CYLINDER, SPHERE }

@export var weapon_class: StringName
## The parts: each part is one shape. Arrays line up by index.
@export var shapes: Array[Shape] = []
## Box size (x, y, z), cylinder (radius, height, 0) or sphere (radius, 0, 0), in metres of the hero's own size.
@export var sizes: Array[Vector3] = []
## Where each part sits relative to the hand.
@export var offsets: Array[Vector3] = []
## Rotation of each part in degrees.
@export var rotations_degrees: Array[Vector3] = []
@export var colors: Array[Color] = []


func part_count() -> int:
	return shapes.size()


## "" when the arrays line up, else a message.
func validate() -> String:
	var n := shapes.size()
	if n == 0:
		return "no parts"
	if sizes.size() != n or offsets.size() != n or rotations_degrees.size() != n or colors.size() != n:
		return "shapes, sizes, offsets, rotations_degrees and colors must all have the same length"
	return ""
