class_name SceneFxLayer
extends Resource
## One layer of a scene effect (SceneFxLook): a camera-facing glow, a mesh from an effect model,
## or a burst of sparks. Presentation only. All numbers are meant to be tuned.

enum Shape { QUAD, SPHERE, MESH, SPARKS }

@export var name: StringName
@export var shape: Shape = Shape.QUAD
@export var texture: Texture2D
## For Shape.MESH: an imported model (FBX) whose first mesh is drawn.
@export var mesh_scene: PackedScene
## Quads turn to face the camera. Meshes and spheres do not.
@export var billboard: bool = true
@export var additive: bool = true
@export var color: Color = Color.WHITE
## Multiplies the colour's red, green and blue (not its see-through part). 1 = as drawn. Above 1
## the layer is brighter than white, which is what makes it bloom (glow only picks up what is over 1).
@export var brightness: float = 1.0
## Size in metres (diameter) at the start and at the end of the layer's life.
@export var size_start: float = 1.0
@export var size_end: float = 1.0
## Seconds after the effect starts, and how long the layer lives.
@export var delay: float = 0.0
@export var life: float = 0.3  # tune-ok
## Share of the life where the layer is brightest (0 = starts at full, then fades).
@export_range(0.0, 1.0) var peak: float = 0.2  # tune-ok
## How fast the size moves from start to end: 1 = steady, 2 = fast at first then settles.
@export var grow_power: float = 2.0  # tune-ok
@export var offset: Vector3 = Vector3.ZERO
## Rotation of a mesh layer in degrees (to stand a flat ripple up toward the camera) and spin around its own axis.
@export var rotation_degrees: Vector3 = Vector3.ZERO
@export var spin_degrees_per_second: float = 0.0
@export_group("Sparks")
@export var spark_count: int = 12  # tune-ok
@export var spark_speed: float = 3.0  # tune-ok
@export var spark_size: float = 0.04  # tune-ok
## Cone the sparks fly out in, in degrees around "up" (180 = every direction).
@export var spark_spread_degrees: float = 180.0  # tune-ok
## Slowest spark's speed as a share of spark_speed.
@export var spark_speed_min_share: float = 0.4  # tune-ok
## How hard sparks brake, as a share of spark_speed (a random value between the two).
@export var spark_damping_min_share: float = 0.8  # tune-ok
@export var spark_damping_max_share: float = 1.6  # tune-ok

## Runtime caches filled by SceneFx (not saved): one material and one mesh per layer, shared by every
## spawn, so a hit never builds a new shader pipeline. An F9 reload makes new layer resources, so
## they start empty again.
var runtime_material: Material
var runtime_mesh: Mesh


## Problems with this layer's numbers (empty = fine).
func validate() -> Array[String]:
	var out: Array[String] = []
	if life <= 0.0:
		out.append("layer %s: life is 0 or less" % name)
	if delay < 0.0:
		out.append("layer %s: delay is negative" % name)
	if shape == Shape.MESH and mesh_scene == null:
		out.append("layer %s: shape MESH needs a mesh_scene" % name)
	if brightness < 0.0:
		out.append("layer %s: brightness is negative" % name)
	if grow_power <= 0.0:
		out.append("layer %s: grow_power is 0 or less" % name)
	if shape == Shape.SPARKS and spark_count <= 0:
		out.append("layer %s: spark_count is 0 or less" % name)
	if shape != Shape.SPARKS and (size_start < 0.0 or size_end < 0.0):
		out.append("layer %s: a size is negative" % name)
	return out
