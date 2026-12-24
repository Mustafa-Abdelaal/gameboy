class_name FxMatter
extends Resource
## What the ground of an arena is made of, as effects paint it: the colours of its chunks and of its dust. A layer that
## names a matter uses these instead of the move's palette, so thrown earth looks like the ground it came from. Another
## arena (metal, snow) needs another file here, not other effects. Files: content/presentation/fx_matters/<id>.tres.
## Colours are plain light amounts, as in the palettes.

@export var id: StringName
@export_group("Chunks")
## The underside and cracks, the faces, and the edge while it is still hot.
@export var low: Color = Color.BLACK
@export var mid: Color = Color.GRAY
@export var hot: Color = Color.ORANGE
@export_group("Dust")
## Its shaded side, its body, and where the light falls on it.
@export var dust_low: Color = Color.BLACK
@export var dust_mid: Color = Color.GRAY
@export var dust_high: Color = Color.WHITE
## Dust takes no light of its own accord: it has these colours at this much ambient light (energy x brightness of the
## colour), gets darker with less, and never darker than `least_light` of them.
@export var full_light: float = 0.25  # tune-ok
@export_range(0.0, 1.0) var least_light: float = 0.3  # tune-ok


## Tone 0 (dark), 1 (body) or 2 (bright) of its chunks or of its dust.
func tone(index: int, chunk: bool) -> Color:
	return ([low, mid, hot] if chunk else [dust_low, dust_mid, dust_high])[index]


## The share of the dust's colours that `environment` lets through.
func light_share(environment: Environment) -> float:
	if environment == null:
		return 1.0
	var ambient := environment.ambient_light_energy * environment.ambient_light_color.srgb_to_linear().get_luminance()
	return clampf(ambient / full_light, least_light, 1.0)


func validate() -> Array[String]:
	var out: Array[String] = []
	if id == &"" or full_light <= 0.0:
		out.append("fx matter %s: it needs an id and a full_light above 0" % id)
	return out
