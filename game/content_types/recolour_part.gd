class_name RecolourPart
extends Resource
## The new colours of one toon material of a model (see SkinRecolour).

## The highest area number plus one: a light map marks 8 areas (material IDs), a second texture set 8 more.
const AREAS := 16  # texture layout size # tune-ok

## Mesh and material this is for, as in the toon preset's ToonSurface.
@export var mesh_name: String
@export var surface_index: int = -1
## Another colour picture with the same layout. Empty = the look's own.
@export var base: Texture2D
@export var base_2: Texture2D
## Dyes: area number (the material ID in the light map: 0 to 7, plus 8 for the second texture set) -> Color. The picture
## keeps its light and dark, the colour becomes the dye's. Alpha is how strong: 0 = as it was, 1 = fully dyed. A colour
## may go above 1 to make a dark area lighter. Hair has one area, 0. An area not listed keeps its colours.
@export var dyes: Dictionary = {}


## The dyes for the shader: 16 values in linear light, alpha 0 where nothing is dyed.
func dyes_16() -> PackedVector4Array:
	var out := PackedVector4Array()
	out.resize(AREAS)
	for area in dyes:
		var c := (dyes[area] as Color).srgb_to_linear()
		out[int(area)] = Vector4(c.r, c.g, c.b, c.a)
	return out


## Problems of this part on `surface`, the toon material it recolours.
func problems(surface: ToonSurface) -> Array[String]:
	var out: Array[String] = []
	if base == null and base_2 == null and dyes.is_empty():
		out.append("it changes nothing (no picture, no dyes)")
	if base_2 != null and not surface.has_second_set():
		out.append("base_2 is set, but this material has no second texture set")
	if surface.kind == ToonSurface.Kind.FACE and not dyes.is_empty():
		out.append("a face cannot be dyed (it is one area, eyes and skin alike); give it another picture in `base`")
	for area in dyes:
		if not area is int or area < 0 or area >= AREAS:
			out.append("dyes: '%s' is not an area number (0 to %d)" % [area, AREAS - 1])
		elif surface.kind == ToonSurface.Kind.HAIR and area != 0:
			out.append("dyes: hair has only area 0, not %d" % area)
		elif area >= 8 and not surface.has_second_set():  # texture layout size # tune-ok
			out.append("dyes: area %d is in the second texture set, which this material does not have" % area)
		if not dyes[area] is Color or dyes[area].a <= 0.0 or dyes[area].a > 1.0:
			out.append("dyes[%s]: needs a colour with a strength (alpha) above 0 and up to 1" % area)
	return out
