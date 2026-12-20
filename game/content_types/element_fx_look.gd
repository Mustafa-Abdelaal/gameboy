class_name ElementFxLook
extends Resource
## The hit effects every hero shares, tinted by the hero's element colours (SkinData.fx_palette): the spark
## under each hit, the burst of a toughness break and the break's text pop. The text, its size and fallback
## colour are VfxConfig's break_*. One file: content/presentation/element_fx.tres. Presentation only.

## Colour names a hero's palette must have to tint these.
const COLORS: Array[StringName] = [&"element", &"element_core", &"element_deep"]

@export_group("Hit spark")
## Its layers pick the three COLORS; its own palette is only the untinted default.
@export var hit: SceneFxLook
## Size of the spark for a light hit, a heavy or ultimate hit, and a crit or kill.
@export var size_light: float
@export var size_heavy: float
@export var size_crit: float

@export_group("Toughness break")
@export var break_burst: SceneFxLook
@export var pop_font: Font
@export var pop_outline_size: int
@export var pop_outline_color: Color
## The text starts this much bigger and slams down to its size.
@export var pop_start_scale: float
## Seconds to slam in, to stay, and to fade away.
@export var pop_in_time: float
@export var pop_hold_time: float
@export var pop_fade_time: float
@export var pop_tilt_degrees: float
## Pixels the text stands above the broken unit's chest, and drifts up while fading.
@export var pop_lift: float
@export var pop_drift: float
## The streak behind the text: its height in pixels and its width as a share of the text's.
@export var pop_bar_height: float
@export var pop_bar_width: float
## Share of the streak that fades out at each end (0 to 0.5), and its opacity in between.
@export var pop_bar_fade: float
@export var pop_bar_alpha: float
## Pixels the text keeps away from the screen edges.
@export var pop_edge_margin: float


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for look: SceneFxLook in [hit, break_burst]:
		if look == null:
			out.append("element fx: a look is missing")
		else:
			for p in look.validate():
				out.append(p)
	if size_light <= 0.0 or size_heavy <= 0.0 or size_crit <= 0.0:
		out.append("element fx: the spark sizes must be above 0")
	if pop_font == null:
		out.append("element fx: pop_font is missing")
	if pop_start_scale <= 0.0 or pop_in_time <= 0.0 or pop_fade_time <= 0.0 or pop_hold_time < 0.0:
		out.append("element fx: pop_start_scale, pop_in_time and pop_fade_time must be above 0, pop_hold_time not negative")
	if pop_outline_size < 0 or pop_bar_height < 0.0 or pop_bar_width < 0.0 or pop_edge_margin < 0.0:
		out.append("element fx: outline, bar and margin must not be negative")
	return out
