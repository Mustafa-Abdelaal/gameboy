class_name StageRing
extends Resource
## A ring of look-alike shapes around the arena (pylons, far prisms, spires), or one floating
## torus. Positions are worked out from a seed, so the same data always builds the same ring.
## Presentation only. Sub-resource of StageData.

@export var shape: StageProp.Shape = StageProp.Shape.BOX
## How many shapes. A TORUS is one centred on the arena: leave 1.
@export var count: int = 1
## Distance from the arena centre; each shape picks one between the two.
@export var radius_min: float = 0.0
@export var radius_max: float = 0.0
## Each shape picks its size between these. Same meaning as StageProp.size.
## TORUS: x = outer diameter, y = tube thickness.
@export var size_min: Vector3 = Vector3.ONE
@export var size_max: Vector3 = Vector3.ONE
## Height of the shape's bottom (the middle of the tube for a TORUS).
@export var base_height: float = 0.0
@export var color: Color = Color.WHITE
@export var emission_energy: float = 0.0
## Turns the whole ring, in degrees.
@export var start_angle_degrees: float = 0.0
@export var random_seed: int = 1
