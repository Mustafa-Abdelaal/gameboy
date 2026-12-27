class_name ToonPreset
extends Resource
## How one skin is shaded in the Honkai: Star Rail toon style (build item B15). Picked by
## SkinData.toon_preset; null keeps the model's own materials. One ToonSurface per mesh, or one per
## material of a mesh (ToonSurface.surface_index). The shader is
## game/battle/toon_body.gdshader and the code that applies it is ToonLook. Files: content/presentation/toon/.
## The face shadow (B16) follows the head bone named below. The ink outline (B17) is set below and per surface (ToonSurface.outline_width).

@export var id: StringName
@export var surfaces: Array[ToonSurface] = []

@export_group("Head (face shadow)")
## The skeleton bone whose turn steers the face shadow. Needed when any surface is a FACE.
@export var head_bone: StringName
## The head's forward and the character's own right, as axes in the head bone's own space.
@export var head_forward_axis := Vector3.ZERO
@export var head_right_axis := Vector3.ZERO

@export_group("Shadow ramp")
## 1 reads the warm ramp, 0 the cool one, between them a blend.
@export_range(0.0, 1.0) var warm_amount := 1.0
## The shadow position is remapped to position x scale + offset before the ramp is read, so the
## darkest shadow is not the ramp's very first column.
@export_range(0.01, 1.0) var ramp_scale := 0.85  # tune-ok
@export_range(0.0, 1.0) var ramp_offset := 0.15  # tune-ok
## How much the sun's cast shadow darkens (0 = the shape never gets cast shadows).
@export_range(0.0, 1.0) var shadow_receive := 1.0
## Share of the stage's ambient colour added back (the engine's own ambient is off in this shader).
@export var ambient_strength := 1.0

@export_group("Rim and glow")
## How far in from the edge the rim reaches (0 to 1 of the edge falloff) and how soft its inner edge is.
@export_range(0.0, 1.0) var rim_width := 0.35  # tune-ok
@export_range(0.001, 0.5) var rim_softness := 0.05  # tune-ok
## How far in from the silhouette a fighter's own edge glow reaches (SkinData.phase_rims).
@export_range(0.0, 1.0) var edge_glow_width := 0.25  # tune-ok
## Where the base colour's alpha is above this, the surface glows (strength per surface).
@export_range(0.0, 1.0) var emission_threshold := 0.5  # tune-ok
@export var emission_tint: Color = Color.WHITE

@export_group("Ink outline")
## Turns the outline on for every surface whose outline_width is above 0.
@export var outline_enabled := false
## Line width in pixels at outline_reference_height screen pixels tall, at outline_ref_distance from the
## camera; scaled to the real screen height. Each surface multiplies it by its own outline_width.
@export var outline_width_px := 2.0  # tune-ok
@export var outline_reference_height := 1080.0  # tune-ok
@export var outline_ref_distance := 8.0  # tune-ok
## The distance scaling (ref_distance / distance) is clamped to this min and max.
@export var outline_width_clamp := Vector2(0.5, 1.5)  # tune-ok
## Metres the hull is pushed away from the camera, so inner lines hide behind the surface.
@export var outline_z_push := 0.0  # tune-ok


## True when any surface is a face.
func has_face() -> bool:
	for s in surfaces:
		if s != null and s.kind == ToonSurface.Kind.FACE:
			return true
	return false


## The first surface for the mesh called `mesh_name`, or null.
func surface_for(mesh_name: String) -> ToonSurface:
	for s in surfaces:
		if s != null and s.mesh_name == mesh_name:
			return s
	return null


## The entry (its place in `surfaces`) for material `surface_index` of the mesh called `mesh_name`:
## the one with that number, else the one for all of them, else -1.
func index_for(mesh_name: String, surface_index: int) -> int:
	var for_all := -1
	for i in surfaces.size():
		var s := surfaces[i]
		if s == null or s.mesh_name != mesh_name:
			continue
		if s.surface_index == surface_index:
			return i
		if s.surface_index < 0 and for_all < 0:
			for_all = i
	return for_all


## Problems with this preset, one line each (empty = fine).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	var label := "toon preset %s" % id
	if id.is_empty():
		out.append("toon preset: id is empty")
	if surfaces.is_empty():
		out.append("%s: no surfaces" % label)
	var seen := {}  # mesh name -> {surface_index: true}
	for i in surfaces.size():
		var s := surfaces[i]
		if s == null:
			out.append("%s: surface %d is empty" % [label, i])
			continue
		var numbers: Dictionary = seen.get_or_add(s.mesh_name, {})
		if numbers.has(s.surface_index):
			out.append("%s: mesh name %s is used by two surfaces" % [label, s.mesh_name])
		elif not numbers.is_empty() and (s.surface_index < 0 or numbers.has(-1)):
			out.append("%s: mesh name %s has both an entry for all materials and a numbered one" % [label, s.mesh_name])
		numbers[s.surface_index] = true
		out.append_array(s.validate("%s, surface %s" % [label, s.mesh_name if not s.mesh_name.is_empty() else str(i)]))
	if has_face():
		if head_bone.is_empty():
			out.append("%s: a face surface needs a head_bone" % label)
		if head_forward_axis.length() < 0.001 or head_right_axis.length() < 0.001:  # tune-ok
			out.append("%s: head_forward_axis and head_right_axis must not be zero" % label)
		elif head_forward_axis.cross(head_right_axis).length() < 0.001 * head_forward_axis.length() * head_right_axis.length():  # tune-ok
			out.append("%s: head_forward_axis and head_right_axis must not be parallel" % label)
	if warm_amount < 0.0 or warm_amount > 1.0:
		out.append("%s: warm_amount must be 0 to 1" % label)
	if ramp_scale <= 0.0 or ramp_scale > 1.0:
		out.append("%s: ramp_scale must be above 0 and at most 1" % label)
	if ramp_offset < 0.0 or ramp_offset > 1.0:
		out.append("%s: ramp_offset must be 0 to 1" % label)
	if ramp_scale + ramp_offset > 1.001:  # tune-ok
		out.append("%s: ramp_scale + ramp_offset is above 1 (the ramp would be read past its end)" % label)
	if shadow_receive < 0.0 or shadow_receive > 1.0:
		out.append("%s: shadow_receive must be 0 to 1" % label)
	if rim_width < 0.0 or rim_width > 1.0 or rim_softness <= 0.0 or rim_softness > 0.5:  # tune-ok
		out.append("%s: rim_width must be 0 to 1 and rim_softness above 0 and at most 0.5" % label)
	if emission_threshold < 0.0 or emission_threshold > 1.0:
		out.append("%s: emission_threshold must be 0 to 1" % label)
	if ambient_strength < 0.0:
		out.append("%s: ambient_strength cannot be negative" % label)
	if outline_width_px < 0.0:
		out.append("%s: outline_width_px cannot be negative" % label)
	if outline_reference_height <= 0.0:
		out.append("%s: outline_reference_height must be above 0" % label)
	if outline_ref_distance <= 0.0:
		out.append("%s: outline_ref_distance must be above 0" % label)
	if outline_width_clamp.x < 0.0 or outline_width_clamp.x > outline_width_clamp.y:
		out.append("%s: outline_width_clamp must be 0 or more with min at most max" % label)
	return out
