class_name StageScatter
extends Resource
## One kind of small thing strewn over a stage's ground (pebbles, tufts of grass). All copies are one MultiMesh, so a
## hundred cost one draw call. Places come from a seed: the same data always strews the same way.
## Presentation only. Sub-resource of StageData.

## What is strewn. Its origin belongs at its foot.
@export var mesh: Mesh
@export var material: Material
@export var count: int = 0
## Distance from the arena centre.
@export var radius_min: float = 0.0
@export var radius_max: float = 0.0
## They lie in this many clumps (0 = evenly spread), each about `clump_radius` meters wide.
@export var clumps: int = 0
@export var clump_radius: float = 1.0
## Each copy picks its size between these.
@export var scale_min: float = 1.0
@export var scale_max: float = 1.0
## Each copy is darker or lighter by up to this share.
@export_range(0.0, 1.0, 0.01) var shade_spread: float = 0.0  # tune-ok
@export var random_seed: int = 1
