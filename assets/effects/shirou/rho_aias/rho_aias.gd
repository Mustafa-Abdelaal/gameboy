@tool
class_name RhoAias
extends Node3D
## Shirou's seven-petal shield (assets/effects/shirou/rho_aias/rho_aias.tscn). The node is the middle of the flower and the
## shield faces its +Z (the enemy). A move drives `open` and `broken`, or calls `show_at(seconds)`; with `play_by_itself` it
## runs through both on its own. The values are set in the scene. More: pipeline/shirou/rho-aias-notes.md.

## How wide the open flower is, in metres.
@export var diameter := 1.0:
	set(value):
		diameter = value
		_show()
## The opening: 0 = nothing, 1 = the full shield, after its pulse. Spark, core with rings, bud, the petals, pulse.
@export_range(0.0, 1.0) var open := 0.0:
	set(value):
		open = value
		_show()
## The closing: 0 = whole, above 0 it breaks into shards, 1 = gone.
@export_range(0.0, 1.0) var broken := 0.0:
	set(value):
		broken = value
		_show()
## Plays by itself from the moment it is in the tree (for filming and looking at it).
@export var play_by_itself := false
@export var loop := false
@export_group("Time in seconds")
@export var open_seconds := 1.0
@export var hold_seconds := 1.0
@export var close_seconds := 1.0
@export_group("Places in the opening (0 to 1)")
@export_range(0.0, 1.0) var spark_end := 0.0
@export_range(0.0, 1.0) var bud_start := 0.0
@export_range(0.0, 1.0) var unwind_start := 0.0
@export_range(0.0, 1.0) var unwind_end := 1.0
@export_group("Strength")
## The violet light the shield throws on what is near it.
@export var light_energy := 0.0

var _materials: Array[ShaderMaterial] = []
var _age := 0.0
var _playing := 0.0


func _ready() -> void:
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var own := part.material_override.duplicate() as ShaderMaterial  # two shields must not share their state
		part.material_override = own
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = diameter
		_materials.append(own)
	_show()


func _process(delta: float) -> void:
	_age += delta
	for material in _materials:
		material.set_shader_parameter(&"age", _age)
	if play_by_itself and not Engine.is_editor_hint():
		_playing += delta
		if loop:
			_playing = fmod(_playing, open_seconds + hold_seconds + close_seconds + 1.0)
		show_at(_playing)


## Sets the whole shield to the moment `seconds` after the spark: opening, holding, then breaking.
func show_at(seconds: float) -> void:
	open = clampf(seconds / open_seconds, 0.0, 1.0)
	broken = clampf((seconds - open_seconds - hold_seconds) / close_seconds, 0.0, 1.0)


func _show() -> void:
	if not is_node_ready():
		return
	$Body.scale = Vector3.ONE * diameter / 2.0
	$Body.visible = open > 0.0 and broken < 1.0
	var spark := smoothstep(0.0, spark_end, open)
	var aim_gone := smoothstep(spark_end, spark_end * 2.0, open)
	var bud := smoothstep(bud_start, unwind_start, open)
	var unwind := clampf(inverse_lerp(unwind_start, unwind_end, open), 0.0, 1.0)
	var pulse := clampf(inverse_lerp(unwind_end, 1.0, open), 0.0, 1.0)
	var gone := 1.0 - smoothstep(0.0, 0.5, broken)
	var values := {
		&"unwind": unwind,
		&"pulse": pulse,
		&"broken": broken,
		&"aim": spark,
		&"aim_gone": aim_gone,
		&"core": smoothstep(spark_end * 0.5, bud_start, open) * (1.0 - bud),
		&"rings": smoothstep(spark_end, spark_end * 2.0, open) * (1.0 - bud),
		&"bud": bud * (1.0 - smoothstep(0.0, 0.45, unwind)),
		&"heart": smoothstep(0.0, 0.5, unwind) * gone,
	}
	for material in _materials:
		for key: StringName in values:
			material.set_shader_parameter(key, values[key])
	$Body/Light.light_energy = light_energy * spark * gone * (1.0 + sin(pulse * PI))
	$Body/Light.omni_range = diameter * 1.5
