class_name SkinRecolour
extends Resource
## Other colours or pictures on the same model (SkinData.recolour). It changes only the colour of the toon materials
## (ToonLook): shape, shadows, shine and every animation stay the base look's.

@export var parts: Array[RecolourPart] = []


## The part for the preset's toon surface with this mesh name and material number (-1 = the whole mesh, as there), or
## null: that material keeps its look.
func part_for(mesh_name: String, index: int) -> RecolourPart:
	for part in parts:
		if part != null and part.mesh_name == mesh_name and part.surface_index == index:
			return part
	return null


## Problems on the toon look `preset` that this recolours.
func problems(preset: ToonPreset) -> Array[String]:
	var out: Array[String] = []
	if preset == null:
		out.append("recolour: the skin has no toon_preset, and only toon materials can be recoloured")
		return out
	if parts.is_empty():
		out.append("recolour: it has no parts, so it changes nothing")
	for i in parts.size():
		var part := parts[i]
		if part == null:
			out.append("recolour: part %d is empty" % i)
			continue
		var on := preset.surfaces.filter(func(s: ToonSurface) -> bool:
			return s != null and s.mesh_name == part.mesh_name and s.surface_index == part.surface_index)
		if on.is_empty():
			out.append("recolour: the toon preset has no material %d on a mesh '%s'" % [part.surface_index, part.mesh_name])
			continue
		if part_for(part.mesh_name, part.surface_index) != part:
			out.append("recolour: two parts for material %d of '%s'" % [part.surface_index, part.mesh_name])
		for p in part.problems(on[0]):
			out.append("recolour: part '%s': %s" % [part.mesh_name, p])
	return out
