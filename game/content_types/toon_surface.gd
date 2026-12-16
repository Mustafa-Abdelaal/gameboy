class_name ToonSurface
extends Resource
## How one mesh of a toon-shaded character is shaded (build item B15): which texture goes where
## and the per-material-ID specular values. Used inside a ToonPreset; the shader is
## game/battle/toon_body.gdshader. Every number here is tuned in the .tres file.

enum Kind { BODY, HAIR, FACE }

## The name of the MeshInstance3D this surface is applied to ("Body", "Hair", "Face", "Weapon"...).
@export var mesh_name: String
## Body: light map and one ramp row per material ID (8). Hair: light map, one ramp row. Face: a base
## colour and the ramps but no light map (neutral shadow, no specular) until the face shader (B16).
@export var kind: Kind = Kind.BODY
## Colour texture. Its alpha is the emission mask.
@export var base: Texture2D
## Light map: R specular and rim mask, G ambient occlusion (0.5 neutral), B specular threshold, A material ID.
@export var light_map: Texture2D
## Shadow colour strips, read by shadow position (x) and material ID (y). Warm is the normal light.
@export var ramp_warm: Texture2D
@export var ramp_cool: Texture2D
## Optional second texture set, used where the mesh's UV x is above 1 (read at x - 1). Welt's body is two sets.
@export var base_2: Texture2D
@export var light_map_2: Texture2D
## True when the mesh has vertex colours with the AO in red (shadow position uses AO x colour red).
@export var vertex_ao := false

@export_group("Specular per material ID")
## Eight entries each, one per material ID 0 to 7. Highlight where pow(N.H, shininess) passes the
## light map's threshold, softened by roughness, scaled by strength and the light map's R.
@export var spec_shininess: PackedFloat32Array = PackedFloat32Array()
@export var spec_roughness: PackedFloat32Array = PackedFloat32Array()
@export var spec_strength: PackedFloat32Array = PackedFloat32Array()
@export var spec_colors: PackedColorArray = PackedColorArray()
## The same four for the second texture set. Empty = the same values as the first set.
@export var spec_shininess_2: PackedFloat32Array = PackedFloat32Array()
@export var spec_roughness_2: PackedFloat32Array = PackedFloat32Array()
@export var spec_strength_2: PackedFloat32Array = PackedFloat32Array()
@export var spec_colors_2: PackedColorArray = PackedColorArray()

@export_group("Glow and rim")
## How strongly the base colour's alpha above the preset's threshold glows (0 = no emission).
@export var emission_strength := 0.0
## Multiplies the colour by 1 + this, so bright parts cross the glow threshold (0 = off).
@export var bloom_boost := 0.0
## Share of the stage rim light this surface takes (0 = none).
@export var rim_strength := 1.0

const MATERIAL_IDS := 8  # tune-ok


func has_light_map() -> bool:
	return kind != Kind.FACE


func has_second_set() -> bool:
	return base_2 != null


## The 16 entries the shader reads: ID 0 to 7 of the first set, then of the second (which falls
## back to the first when it has none). Empty arrays give zeros (no specular).
func shininess_16() -> PackedFloat32Array:
	return _floats_16(spec_shininess, spec_shininess_2)


func roughness_16() -> PackedFloat32Array:
	return _floats_16(spec_roughness, spec_roughness_2)


func strength_16() -> PackedFloat32Array:
	return _floats_16(spec_strength, spec_strength_2)


func colors_16() -> PackedColorArray:
	var out := PackedColorArray()
	var first := spec_colors if spec_colors.size() == MATERIAL_IDS else _white_8()
	var second := spec_colors_2 if spec_colors_2.size() == MATERIAL_IDS else first
	out.append_array(first)
	out.append_array(second)
	return out


## Problems with this surface, one line each (empty = fine). `label` names it in the messages.
func validate(label: String) -> PackedStringArray:
	var out := PackedStringArray()
	if mesh_name.is_empty():
		out.append("%s: mesh_name is empty" % label)
	if base == null:
		out.append("%s: base texture is missing" % label)
	if ramp_warm == null or ramp_cool == null:
		out.append("%s: ramp_warm and ramp_cool are both needed" % label)
	if has_light_map() and light_map == null:
		out.append("%s: a %s surface needs a light_map" % [label, Kind.keys()[kind]])
	if base_2 != null and has_light_map() and light_map_2 == null:
		out.append("%s: base_2 is set but light_map_2 is missing" % label)
	if base_2 == null and light_map_2 != null:
		out.append("%s: light_map_2 is set but base_2 is missing" % label)
	var first_needed := has_light_map()
	for entry in [["spec_shininess", spec_shininess.size(), spec_shininess_2.size()],
			["spec_roughness", spec_roughness.size(), spec_roughness_2.size()],
			["spec_strength", spec_strength.size(), spec_strength_2.size()],
			["spec_colors", spec_colors.size(), spec_colors_2.size()]]:
		# Highlight colours may be left out (white); the three numbers may not.
		var optional: bool = entry[0] == "spec_colors"
		if (first_needed or entry[1] != 0) and entry[1] != MATERIAL_IDS and not (optional and entry[1] == 0):
			out.append("%s: %s has %d entries, it needs exactly %d" % [label, entry[0], entry[1], MATERIAL_IDS])
		if entry[2] != 0 and entry[2] != MATERIAL_IDS:  # tune-ok
			out.append("%s: %s_2 has %d entries, it needs exactly %d (or none)" % [label, entry[0], entry[2], MATERIAL_IDS])  # tune-ok
	for v in spec_shininess + spec_shininess_2:
		if v < 0.0:
			out.append("%s: a shininess is negative" % label)
			break
	for v in spec_roughness + spec_roughness_2:
		if v < 0.0:
			out.append("%s: a roughness is negative" % label)
			break
	if emission_strength < 0.0 or bloom_boost < 0.0 or rim_strength < 0.0:
		out.append("%s: emission_strength, bloom_boost and rim_strength cannot be negative" % label)
	return out


func _floats_16(first: PackedFloat32Array, second: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var a := first
	if a.size() != MATERIAL_IDS:
		a = PackedFloat32Array()
		a.resize(MATERIAL_IDS)
	var b := second if second.size() == MATERIAL_IDS else a
	out.append_array(a)
	out.append_array(b)
	return out


func _white_8() -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(MATERIAL_IDS)
	out.fill(Color.WHITE)
	return out
