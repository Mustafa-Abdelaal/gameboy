class_name ThrownBlade
extends Resource
## One sword that leaves the hand, flies spinning along a path and is gone (ThrownBladesLook). Presentation only.

## The weapon itself, the same scene the hand holds.
@export var weapon: PackedScene
@export var scale: float = 1.0
## The path: x = seconds after the schedule starts, y = how far to the enemy (0 = where the thrower stands,
## 1 = where the enemy stands, past 1 = behind it), z = metres to the thrower's right, w = metres above the floor.
## The sword appears at the first key and is gone at the last.
@export var keys: Array[Vector4] = []
## Turns per second; negative turns the other way.
@export var spin_turns: float = 4.0  # tune-ok
## The disc it spins in, as a turn of the whole disc in degrees. Zero = facing back along the throw.
@export var disc_degrees: Vector3 = Vector3.ZERO
## The light round the sword (swirl, hot middle, streak): it flies along without spinning, its X axis along the flight.
@export var light: GravityFxLook
## Painted over the weapon's own metal, so it only just shows inside the light. Empty = plain metal.
@export var shine: Material
