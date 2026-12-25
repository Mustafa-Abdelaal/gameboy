class_name CloseUpFace
extends Resource
## One skin's part in the close-up look (CloseUpLook): which meshes are its face and fringe, and which face
## pixels show through that fringe. A skin with a toon preset needs `face_meshes` only when the preset has none.

@export var skin_id: StringName
## The meshes that get the close-up face light. Empty = the toon preset's FACE surfaces.
@export var face_meshes: Array[StringName] = []
## The hair that hangs in front of the brows. Only these meshes let them show.
@export var fringe_meshes: Array[StringName] = []
## Meshes drawn through the fringe whole (a brow mesh, pupils).
@export var through_meshes: Array[StringName] = []
## Meshes where only some pixels show through: those inside `through_uv`, and those darker than `dark_below`.
@export var marked_meshes: Array[StringName] = []
## Areas of the marked meshes' texture (UV) that show through whole, at most 4: the brows.
@export var through_uv: Array[Rect2] = []
## Texture pixels darker than this (linear brightness) show through: lashes and the eye line. 0 = none.
@export_range(0.0, 1.0) var dark_below := 0.0
## The shown-through pixels are multiplied by this colour (white = as painted). Darken pale brows that would
## vanish against pale hair, as Honkai: Star Rail does.
@export var through_tint := Color.WHITE
## Above 0: the `through_meshes` are drawn through the fringe a second time this many metres higher, so a
## hair-thin brow mesh still reads at battle distance.
@export_range(0.0, 0.01) var through_thicken := 0.0  # tune-ok


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if skin_id.is_empty():
		out.append("close-up face: skin_id is empty")
	if through_uv.size() > 4:  # tune-ok
		out.append("close-up face %s: at most 4 through_uv areas" % skin_id)
	if dark_below < 0.0 or dark_below > 1.0:
		out.append("close-up face %s: dark_below must be 0 to 1" % skin_id)
	if (not through_meshes.is_empty() or not marked_meshes.is_empty()) and fringe_meshes.is_empty():
		out.append("close-up face %s: meshes show through, but no fringe_meshes" % skin_id)
	if maxf(through_tint.r, maxf(through_tint.g, through_tint.b)) <= 0.0 or through_tint.r > 1.0 or through_tint.g > 1.0 or through_tint.b > 1.0:
		out.append("close-up face %s: through_tint must be a colour from 0 to 1, not black" % skin_id)
	if through_thicken < 0.0 or (through_thicken > 0.0 and through_meshes.is_empty()):
		out.append("close-up face %s: through_thicken must not be negative, and needs through_meshes" % skin_id)
	return out
