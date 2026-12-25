class_name StageShafts
extends Resource
## Light shafts around a stage: wide, faint, soft beams that slant like the stage's own sunlight (`key_angle_degrees`
## of its lighting). Drawn behind everything in the battle circle. Presentation only. Sub-resource of StageAmbience.

## Where each beam meets the ground and how wide it is, all meters: (x, z, width). Outside the battle circle.
@export var spots: Array[Vector3] = []
@export var length: float = 0.0
@export var color: Color = Color.WHITE
## Brightness in the middle of a beam.
@export var strength: float = 0.0
## Each grows dimmer by up to this share and back, in about this many seconds.
@export_range(0.0, 1.0, 0.01) var breathe: float = 0.0  # tune-ok
@export var breathe_seconds: float = 1.0
## How much brighter and darker streaks run along the beam (0 = even).
@export_range(0.0, 1.0, 0.01) var streaks: float = 0.0  # tune-ok
## Closer to the camera than x a beam is gone, from y on it shows in full (meters).
@export var near_fade: Vector2 = Vector2.ZERO
@export var random_seed: int = 1
