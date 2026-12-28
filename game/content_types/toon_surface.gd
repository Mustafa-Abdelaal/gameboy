class_name ToonSurface
extends Resource
## How one mesh of a toon-shaded character is shaded (build item B15): which texture goes where
## and the per-material-ID specular values. Used inside a ToonPreset; the shader is
## game/battle/toon_body.gdshader (face surfaces: toon_face.gdshader). Every number here is tuned in the .tres file.

enum Kind { BODY, HAIR, FACE }

## The name of the MeshInstance3D this surface is applied to ("Body", "Hair", "Face", "Weapon"...).
@export var mesh_name: String
## Which material of that mesh this entry is for (Godot calls each one a "surface"), counted from 0.
## -1 = all of them.
@export var surface_index := -1
## Body: light map and one ramp row per material ID (8). Hair: light map, one ramp row. Face: a base
## colour, a face map and a shadow colour (shader toon_face.gdshader); no light map, no specular.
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
## Above 0: pixels whose `base` alpha is lower than this are cut away (hair tips and lashes painted on flat strips).
@export_range(0.0, 1.0) var alpha_cut := 0.0

@export_group("Face (Kind.FACE only)")
## The face map: its alpha is the shadow threshold per UV column (low where the shadow starts first).
@export var face_map: Texture2D
## The light colour in the face's shadow (what the nose and cheek shadow looks like).
@export var face_shadow_color: Color = Color(0.875, 0.749, 0.776)  # tune-ok
## Width of the shadow edge (0 = hard).
@export_range(0.0, 0.2) var face_shadow_softness := 0.01  # tune-ok
## Mirror U for the face map lookup (a mesh built mirrored, like Welt's Face_Mask).
@export var face_map_flip_u := false
## An area of the face map (UV) whose painted shadow is faded: a nose patch that reads as a flat triangle.
## Empty = none.
@export var face_nose_area := Rect2()
## How much of the painted shadow stays inside `face_nose_area` (1 = as painted, 0 = gone).
@export_range(0.0, 1.0) var face_nose_strength := 1.0  # tune-ok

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
## Share of the fighter's own glowing silhouette (boss phase, big-move warning) this surface takes. 0 for thin cloth,
## which is seen edge-on when it streams and would turn pale all over.
@export_range(0.0, 1.0) var edge_glow_strength := 1.0

## Parts whose colour is near this glow (for art whose alpha is no emission mask): eyes, gems, bright lines.
@export var glow_key: Color = Color.BLACK
## How far from glow_key a colour may be (in gamma space) and still glow.
@export_range(0.0, 1.0) var glow_key_range := 0.2  # tune-ok
## Glow strength of those parts (0 = off).
@export var glow_key_strength := 0.0

@export_group("Ink outline")
## Multiplies the preset's outline width on this surface (0 = no outline here).
@export var outline_width := 0.0
## The line colour: dark, leaning toward the surface's own hue.
@export var outline_color: Color = Color(0.05, 0.03, 0.05)  # tune-ok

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
	if surface_index < -1:
		out.append("%s: surface_index must be -1 (all) or 0 and up" % label)
	if base == null:
		out.append("%s: base texture is missing" % label)
	if kind == Kind.FACE and face_map == null:
		out.append("%s: a FACE surface needs a face_map" % label)
	if face_nose_strength < 0.0 or face_nose_strength > 1.0:
		out.append("%s: face_nose_strength must be 0 to 1" % label)
	if face_shadow_softness < 0.0:
		out.append("%s: face_shadow_softness cannot be negative" % label)
	if alpha_cut < 0.0 or alpha_cut >= 1.0:
		out.append("%s: alpha_cut must be 0 to below 1" % label)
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
	if glow_key_strength < 0.0 or glow_key_range < 0.0:
		out.append("%s: glow_key_strength and glow_key_range cannot be negative" % label)
	if outline_width < 0.0:
		out.append("%s: outline_width cannot be negative" % label)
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
