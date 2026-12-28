class_name AuraLook
extends Resource
## The fire a fighter carries all the time (SkinData.aura, drawn by AuraFx). Presentation only.

## The puffs' shader (game/battle/aura_flame.gdshader).
@export var material: ShaderMaterial
@export var emitters: Array[AuraEmitter]
## A flickering light on this bone (energy 0 = none).
@export var light_bone: StringName
@export var light_color: Color = Color.WHITE
@export var light_energy: float = 0.0  # tune-ok
@export var light_range: float = 3.0  # tune-ok
## Share of the energy the flicker takes away, and how many flickers a second.
@export_range(0.0, 1.0) var flicker: float = 0.25  # tune-ok
@export var flicker_speed: float = 7.0  # tune-ok
## Seconds the light takes to die with its bearer.
@export var fade_out: float = 0.8  # tune-ok
## Share of the fire and its light shown per phase (0 .. 1), indexed like SkinData.phase_tints. Empty = all of it.
@export var phase_strength: Array[float] = []


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if material == null or material.shader == null:
		out.append("aura: no shader material")
	if emitters.is_empty():
		out.append("aura: no emitters")
	for e in emitters:
		if e == null:
			out.append("aura: an empty emitter")
		else:
			out.append_array(e.validate())
	if phase_strength.any(func(s: float) -> bool: return s < 0.0 or s > 1.0):
		out.append("aura: phase_strength must lie between 0 and 1")
	if light_energy < 0.0 or light_range <= 0.0 or flicker_speed < 0.0 or fade_out <= 0.0:
		out.append("aura: light values must not be negative, light_range and fade_out above 0")
	return out


## The bones the aura names that `skeleton` lacks (a wrong name would mean no fire, silently).
func missing_bones(skeleton: Skeleton3D) -> PackedStringArray:
	var out := PackedStringArray()
	var names: Array[StringName] = []
	for e in emitters:
		if e != null:
			names.append(e.bone)
			names.append(e.bone_to)
	names.append(light_bone)
	for bone in names:
		if not bone.is_empty() and skeleton.find_bone(bone) < 0:
			out.append(String(bone))
	return out
