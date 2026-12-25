class_name GravityFxLayer
extends Resource
## One layer of a layered effect (GravityFxLook; used by Welt's and Saber's ultimates): a mesh or a swarm of meshes with its own shader
## material, alive for a part of the scene's time. Every look number is on the material, every timing
## number here. Presentation only.

## QUAD stands upright in XY (the shader may turn it to the camera), FLAT lies on the floor plane,
## SPHERE and TUBE are unit sized; CHUNKS and STREAKS are swarms moved by gravity_fx_swarm.gdshaderinc;
## BLADES (swords) and BLADE_TRAILS (their wakes) are swarms moved by gravity_fx_blades.gdshaderinc.
## CLUSTER is one mesh of crystal shards listed in `shards` (gravity_fx_cluster.gdshader); SPIKES is a
## swarm of `mesh` shards erupting from the floor (gravity_fx_spikes.gdshader). MESH is one imported `mesh`,
## as it is, in metres times the layer's size (crystals: gravity_fx_shard.gdshader).
enum Shape { QUAD, FLAT, SPHERE, TUBE, CHUNKS, STREAKS, BLADES, BLADE_TRAILS, CLUSTER, SPIKES, MESH }

@export var name: StringName
@export var shape: Shape = Shape.QUAD
@export var material: ShaderMaterial
## Seconds after the scene starts, and how long the layer lives.
@export var delay: float
@export var life: float = 1.0  # tune-ok
## Diameter in metres at the start and the end of the layer's life (a swarm: a multiplier, 1 = as is).
@export var size_start: float = 1.0  # tune-ok
@export var size_end: float = 1.0  # tune-ok
## How the size moves: 1 = steady, above 1 = fast first then settles, below 1 = slow first then rushes.
@export var grow_power: float = 1.0  # tune-ok
## TUBE: its height in metres.
@export var height: float = 1.0  # tune-ok
## Shares of the life spent fading in and fading out.
@export_range(0.0, 1.0) var fade_in: float = 0.1  # tune-ok
@export_range(0.0, 1.0) var fade_out: float = 0.2  # tune-ok
@export var offset: Vector3
@export var rotation_degrees: Vector3
## Turn around the layer's own up axis.
@export var spin_degrees_per_second: float
## Added to offset and rotation_degrees over the life, eased like the size (grow_power): a layer that
## flies or swings.
@export var travel: Vector3
@export var turn_degrees: Vector3
## CLUSTER: three vectors per shard: where its base is, where its tip is (metres, layer space), then
## (radius in metres, seconds after the layer starts that it grows, 0).
@export var shards: PackedVector3Array
## MESH and SPIKES: the shape to draw (tools/hsr/bake_crystal_meshes.gd makes the crystals). CHUNKS may
## have one too, about a metre across, instead of the plain stone.
@export var mesh: Mesh
## Swarms: how many, and the seed that places them (the same picture every time).
@export var count: int = 0
@export var seed_value: int = 1  # tune-ok
## A bright full-screen-ish layer: dimmed when the player switched screen flashes off.
@export var flash: bool


func is_swarm() -> bool:
	return shape == Shape.CHUNKS or shape == Shape.STREAKS or shape == Shape.BLADES or shape == Shape.BLADE_TRAILS or shape == Shape.SPIKES


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if material == null or material.shader == null:
		out.append("layer %s: no shader material" % name)
	if life <= 0.0 or delay < 0.0:
		out.append("layer %s: life must be above 0 and delay not negative" % name)
	if size_start < 0.0 or size_end < 0.0 or grow_power <= 0.0 or height <= 0.0:
		out.append("layer %s: sizes must not be negative, grow_power and height above 0" % name)
	if is_swarm() and count <= 0:
		out.append("layer %s: a swarm needs a count" % name)
	if shape == Shape.CLUSTER and (shards.is_empty() or shards.size() % 3 != 0):  # tune-ok
		out.append("layer %s: a cluster needs shards, three vectors each" % name)
	if mesh == null and (shape == Shape.MESH or shape == Shape.SPIKES):
		out.append("layer %s: a mesh or spikes layer needs a mesh" % name)
	return out
