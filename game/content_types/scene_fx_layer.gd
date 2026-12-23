class_name SceneFxLayer
extends Resource
## One layer of a scene effect (SceneFxLook): a camera-facing glow, a mesh from an effect model,
## or a burst of sparks. Presentation only. All numbers are meant to be tuned.

enum Shape { QUAD, SPHERE, MESH, SPARKS, RING, SLASH, COLUMN, SHARDS }

@export var name: StringName
@export var shape: Shape = Shape.QUAD
@export var texture: Texture2D
## For Shape.MESH: an imported model (FBX) whose first mesh is drawn.
@export var mesh_scene: PackedScene
## For Shape.MESH: a plain Mesh (an .obj, or a sized quad). Wins over `mesh_scene`.
@export var mesh: Mesh
## Quads turn to face the camera. Meshes and spheres do not.
@export var billboard: bool = true
## QUAD with its own colours: the facing quad grows with size_start and size_end. Off keeps it 1 m
## across whatever the size says (how the older looks were tuned). Mask layers always grow.
@export var billboard_scales: bool = false
## -1 = the texture's own colours. 0, 1, 2 or 3 = use its red, green, blue or alpha channel as a white
## mask, tinted by the layer colour (for textures that pack several masks).
@export_range(-1, 3) var texture_channel: int = -1  # tune-ok
## Mask layers only: a noise texture that eats the shape away, so a hit breaks up instead of only
## fading. Empty = no erosion.
@export var erode_texture: Texture2D
## Share of the life where the erosion starts.
@export_range(0.0, 1.0) var erode_from: float = 0.3  # tune-ok
@export var additive: bool = true
@export var color: Color = Color.WHITE
## A colour name from the look's palette. When set (and in the palette) it replaces `color`.
@export var palette_color: StringName
## Mask QUAD layers: how much of the radius fades away toward the edge, so a square card reads as a
## soft round one. 0 = off.
@export_range(0.0, 1.0) var mask_edge_fade: float = 0.0  # tune-ok
## Stretches the layer on its own axes after sizing (a dome flattened to a disc). One = as is.
@export var squash: Vector3 = Vector3.ONE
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
## Share of the life over which the size grows from size_start to size_end (1 = the whole life).
@export_range(0.01, 1.0) var grow_share: float = 1.0  # tune-ok
## Share of the life where the layer is still at full strength before it fades out (not SPARKS or
## SHARDS; below `peak` it is the same as `peak`). 1 = never fades out by itself.
@export_range(0.0, 1.0) var hold_until: float = 0.0  # tune-ok
@export var offset: Vector3 = Vector3.ZERO
## When on, `offset` is read in the camera's axes (x right, y up, z toward the camera) instead of the world's, so
## a slash arc can be put across the target and in front of its body from whichever side the camera looks.
@export var offset_in_view: bool = false
## Rotation of a mesh layer in degrees (to stand a flat ripple up toward the camera) and spin around its own axis.
@export var rotation_degrees: Vector3 = Vector3.ZERO
@export var spin_degrees_per_second: float = 0.0
@export_group("Movement (not SPARKS or SHARDS)")
## When on, the layer moves from `offset` to `offset_end` (world axes) and turns by `turn_degrees` over
## `move_share` of its life, then rests there: a disc coming down, a falling rock.
@export var moves: bool = false
@export var offset_end: Vector3 = Vector3.ZERO
@export var turn_degrees: Vector3 = Vector3.ZERO
@export_range(0.01, 1.0) var move_share: float = 1.0  # tune-ok
## 1 = steady, above 1 = slow first then rushing (a fall), below 1 = fast first then settling.
@export var move_power: float = 1.0  # tune-ok
## QUAD with its own colours, for a 2x2 texture: draw one quarter (0 to 3, left to right, top to
## bottom). -1 = the whole texture.
@export_range(-1, 3) var atlas_cell: int = -1  # tune-ok
@export_group("Shader shapes (RING, SLASH and COLUMN)")
## The colour the layer moves toward over its life, and the share of life where the move starts.
## `end_palette_color` (a palette name) wins over `end_color`. Equal to the start colour = no change.
@export var end_color: Color = Color.WHITE
@export var end_palette_color: StringName
@export_range(0.0, 1.0) var color_mix_from: float = 0.0  # tune-ok
## SLASH only: the hot colour at the bright head (a palette name wins over core_color).
@export var core_color: Color = Color.WHITE
@export var core_palette_color: StringName
## RING: width of the band as a share of the radius, how soft its edges are, and the wobble in it.
@export_range(0.01, 1.0) var ring_band_width: float = 0.2  # tune-ok
@export_range(0.0, 1.0) var ring_edge_soft: float = 0.1  # tune-ok
@export_range(0.0, 1.0) var ring_noise_amount: float = 0.3  # tune-ok
@export var ring_noise_scale: float = 4.0  # tune-ok
@export var ring_noise_speed: float = 1.0  # tune-ok
## RING: 0 = a circle, 3 or more = a polygon with that many sides (6 = a hexagon), its corners on the radius.
## `spin_degrees_per_second` turns the polygon and its wobble inside the quad.
@export var ring_sides: int = 0  # tune-ok
## COLUMN: an upright tube standing on the layer's place. `size_start`/`size_end` are its width; this is
## its height in metres, and the share of the height where it starts to fade away toward the top.
## `ring_edge_soft` softens its sides.
@export var column_height: float = 3.0  # tune-ok
@export_range(0.0, 1.0) var column_fade_from: float = 0.4  # tune-ok
## SLASH: the arc's length in degrees, its thickness as a share of the radius, how long the lit tail
## behind the head is (share of the arc), the share of life the head takes to cross, how fast it
## starts (below 1 = fast then slow), and how hard the brightness flickers (0 = steady).
@export_range(10.0, 360.0) var arc_degrees: float = 140.0  # tune-ok
@export_range(0.02, 1.0) var arc_width: float = 0.3  # tune-ok
@export_range(0.05, 2.0) var slash_tail: float = 0.6  # tune-ok
@export_range(0.05, 1.0) var sweep_end: float = 0.5  # tune-ok
@export_range(0.1, 3.0) var sweep_power: float = 0.5  # tune-ok
@export_range(0.0, 1.0) var flicker: float = 0.0  # tune-ok
@export var flicker_speed: float = 30.0  # tune-ok
@export_group("Sparks and shards")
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
## Pull downward in metres per second squared (0 = none).
@export var spark_gravity: float = 0.0  # tune-ok
## 1 = all at once; lower = they keep coming for that much of the life (0 = spread over the whole life).
@export_range(0.0, 1.0) var spark_explosiveness: float = 1.0  # tune-ok
## Radius of the ball the sparks start in (0 = all from one point).
@export var spark_emit_radius: float = 0.0  # tune-ok
## SHARDS: thin solid slivers that point where they fly; `spark_size` is the width, this the length.
@export var shard_length: float = 0.25  # tune-ok

@export_group("Scrolling (mask layers)")
## Mask layers only: how far the picture slides across the shape, in texture widths per second (x along
## the texture's width, y along its height). 0,0 = still (the default). A tube mesh with a streak texture
## and a scroll along its length makes streaks rush past; positive y moves the picture toward the lower v.
@export var scroll: Vector2 = Vector2.ZERO
## Mask layers only: how many times the texture repeats across the shape (2,1 = twice around). 1,1 = once.
@export var scroll_tiles: Vector2 = Vector2.ONE
## Mask layers only: where the picture starts, in texture widths. With scroll_tiles 1,0.25 this picks one
## picture out of a texture that holds four stacked ones.
@export var scroll_from: Vector2 = Vector2.ZERO

## Runtime caches filled by SceneFx (not saved): one material and one mesh per layer, shared by every
## spawn, so a hit never builds a new shader pipeline. An F9 reload makes new layer resources, so
## they start empty again.
var runtime_material: Material
## The same for a spawn played in another palette than the look's own: palette -> material.
var runtime_by_palette: Dictionary = {}
var runtime_mesh: Mesh


## Forgets the shared material and mesh, so the next spawn builds them again from the current numbers
## (the F10 panel calls this after an edit). Effects already on screen keep what they hold.
func drop_runtime() -> void:
	runtime_material = null
	runtime_by_palette.clear()
	runtime_mesh = null


## Problems with this layer's numbers (empty = fine).
func validate() -> Array[String]:
	var out: Array[String] = []
	if life <= 0.0:
		out.append("layer %s: life is 0 or less" % name)
	if delay < 0.0:
		out.append("layer %s: delay is negative" % name)
	if shape == Shape.MESH and mesh == null and mesh_scene == null:
		out.append("layer %s: shape MESH needs a mesh or a mesh_scene" % name)
	if texture_channel < -1 or texture_channel > 3:  # tune-ok
		out.append("layer %s: texture_channel must be -1 to 3" % name)
	if texture_channel >= 0 and texture == null:
		out.append("layer %s: texture_channel needs a texture" % name)
	if texture_channel >= 0 and (shape == Shape.RING or shape == Shape.SLASH or shape == Shape.COLUMN or shape == Shape.SHARDS):
		out.append("layer %s: texture_channel works on QUAD, SPHERE, MESH and SPARKS only" % name)
	if erode_texture != null and texture_channel < 0:
		out.append("layer %s: erode_texture needs a texture_channel" % name)
	if moves and move_power <= 0.0:
		out.append("layer %s: move_power is 0 or less" % name)
	if moves and move_share <= 0.0:
		out.append("layer %s: move_share is 0 or less" % name)
	if atlas_cell < -1 or atlas_cell > 3:  # tune-ok
		out.append("layer %s: atlas_cell must be -1 to 3" % name)
	if atlas_cell >= 0 and (shape != Shape.QUAD or texture_channel >= 0):
		out.append("layer %s: atlas_cell works on a QUAD with its own colours" % name)
	if squash.x <= 0.0 or squash.y <= 0.0 or squash.z <= 0.0:
		out.append("layer %s: squash must be above 0 on every axis" % name)
	if scroll_tiles.x <= 0.0 or scroll_tiles.y <= 0.0:
		out.append("layer %s: scroll_tiles must be above 0 on both axes" % name)
	if uses_scroll() and texture_channel < 0:
		out.append("layer %s: scroll, scroll_tiles and scroll_from need a texture_channel" % name)
	if mask_edge_fade > 0.0 and texture_channel < 0:
		out.append("layer %s: mask_edge_fade needs a texture_channel" % name)
	if brightness < 0.0:
		out.append("layer %s: brightness is negative" % name)
	if grow_power <= 0.0:
		out.append("layer %s: grow_power is 0 or less" % name)
	if (shape == Shape.SPARKS or shape == Shape.SHARDS) and spark_count <= 0:
		out.append("layer %s: spark_count is 0 or less" % name)
	if shape == Shape.RING and ring_band_width <= 0.0:
		out.append("layer %s: ring_band_width is 0 or less" % name)
	if shape == Shape.RING and ring_sides != 0 and ring_sides < 3:  # tune-ok
		out.append("layer %s: ring_sides must be 0 (circle) or at least 3" % name)
	if shape == Shape.COLUMN and column_height <= 0.0:
		out.append("layer %s: column_height is 0 or less" % name)
	if shape == Shape.SHARDS and shard_length <= 0.0:
		out.append("layer %s: shard_length is 0 or less" % name)
	if spark_explosiveness < 0.0 or spark_explosiveness > 1.0 or spark_emit_radius < 0.0:
		out.append("layer %s: spark_explosiveness must be 0 to 1 and spark_emit_radius not negative" % name)
	if shape == Shape.SLASH and (arc_degrees <= 0.0 or arc_width <= 0.0 or slash_tail <= 0.0):
		out.append("layer %s: arc_degrees, arc_width and slash_tail must be above 0" % name)
	if grow_share <= 0.0:
		out.append("layer %s: grow_share is 0 or less" % name)
	if shape != Shape.SPARKS and shape != Shape.SHARDS and (size_start < 0.0 or size_end < 0.0):
		out.append("layer %s: a size is negative" % name)
	return out


## True when the layer moves, repeats or offsets its texture (otherwise the plain texture lookup is used).
func uses_scroll() -> bool:
	return scroll != Vector2.ZERO or scroll_tiles != Vector2.ONE or scroll_from != Vector2.ZERO


## Palette colour names this layer asks for (the look checks they exist).
func palette_names() -> Array[StringName]:
	var out: Array[StringName] = []
	for n in [palette_color, end_palette_color, core_palette_color]:
		if n != &"":
			out.append(n)
	return out
