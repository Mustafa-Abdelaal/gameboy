class_name SceneFxPalette
extends Resource
## A list of named colours that scene effect layers pick from (SceneFxLayer.palette_color), so a
## whole fighter's effects change colour from one file. Presentation only.

@export var id: StringName
## Colour name to colour. Keep names short and by role ("violet", "ring_end", "white").
@export var colors: Dictionary = {}


## The named colour, or `fallback` when the name is empty or not in the palette.
func pick(color_name: StringName, fallback: Color) -> Color:
	if color_name == &"" or not colors.has(color_name):
		return fallback
	return colors[color_name] as Color


func has_color(color_name: StringName) -> bool:
	return colors.has(color_name)


func validate() -> Array[String]:
	var out: Array[String] = []
	if colors.is_empty():
		out.append("palette %s: no colours" % id)
	for key in colors:
		if not colors[key] is Color:
			out.append("palette %s: %s is not a colour" % [id, key])
	return out
