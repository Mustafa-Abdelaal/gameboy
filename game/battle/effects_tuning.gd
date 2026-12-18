class_name EffectsTuning
extends RefCounted
## What the F10 panel's Effects section needs to know, apart from any scene (B24): which effect looks the
## last move used, which fields of a layer are worth a slider for its shape, and which are colours.
## Only names and structure live here; every value stays in the .tres files.

const S := SceneFxLayer.Shape

## Numbers every layer has.
const COMMON_NUMBERS: Array[String] = [
	"brightness", "size_start", "size_end", "delay", "life", "peak", "grow_power", "grow_share", "spin_degrees_per_second",
]
## Extra numbers by shape. A shape not listed here has none.
const SHAPE_NUMBERS := {
	S.RING: ["hold_until", "color_mix_from", "ring_band_width", "ring_edge_soft", "ring_noise_amount", "ring_noise_scale", "ring_noise_speed", "ring_sides"],
	S.SLASH: ["hold_until", "color_mix_from", "arc_degrees", "arc_width", "slash_tail", "sweep_end", "sweep_power", "flicker", "flicker_speed"],
	S.SPARKS: ["spark_count", "spark_speed", "spark_size", "spark_spread_degrees", "spark_speed_min_share", "spark_damping_min_share", "spark_damping_max_share", "spark_gravity", "spark_explosiveness", "spark_emit_radius"],
	S.SHARDS: ["spark_count", "spark_speed", "spark_size", "spark_spread_degrees", "spark_speed_min_share", "spark_damping_min_share", "spark_damping_max_share", "spark_gravity", "spark_explosiveness", "spark_emit_radius", "shard_length"],
	S.COLUMN: ["hold_until", "color_mix_from", "ring_edge_soft", "column_height", "column_fade_from"],
}
## Colour fields of a layer, each with the palette-name field that overrides it. A shape lists the colours it uses.
const COLORS_ALL := [["color", "palette_color"]]
const COLORS_SHADER := [["end_color", "end_palette_color"]]
const COLORS_SLASH := [["core_color", "core_palette_color"]]
## The numbers of a WeaponTrailLook worth a slider.
const TRAIL_NUMBERS: Array[String] = [
	"lifetime", "max_samples", "subdivisions", "brightness", "fade_power", "taper_power", "edge_softness", "break_distance",
]
const TRAIL_COLORS: Array[String] = ["base_color", "tip_color"]


## Names of the layer's numeric fields that are worth tuning for its shape, in display order.
static func number_fields(layer: SceneFxLayer) -> Array[String]:
	var out: Array[String] = []
	out.append_array(COMMON_NUMBERS)
	if layer.shape == S.SPARKS or layer.shape == S.SHARDS:
		out.erase("size_start")
		out.erase("size_end")
		out.erase("grow_power")
		out.erase("grow_share")
		out.erase("spin_degrees_per_second")
		out.erase("peak")
	if SHAPE_NUMBERS.has(layer.shape):
		out.append_array(SHAPE_NUMBERS[layer.shape])
	return out


## [colour field, palette-name field] pairs the layer uses.
static func color_fields(layer: SceneFxLayer) -> Array:
	var out: Array = COLORS_ALL.duplicate()
	if layer.shape == S.RING or layer.shape == S.SLASH or layer.shape == S.COLUMN:
		out.append_array(COLORS_SHADER)
	if layer.shape == S.SLASH:
		out.append_array(COLORS_SLASH)
	return out


## The scene effect looks a style's hit uses (empty when the style plays no effect scene). The scene is
## instantiated once to read its look, then freed; the look is the same cached resource the battle plays.
static func looks_of(style: EffectStyle) -> Array[SceneFxLook]:
	var out: Array[SceneFxLook] = []
	if style == null or style.hit_scene == null:
		return out
	var node := style.hit_scene.instantiate()
	if node is SceneFx and (node as SceneFx).look != null:
		out.append((node as SceneFx).look)
	node.free()
	return out


## Sorted colour names of a palette (the picker's items).
static func palette_names(palette: SceneFxPalette) -> Array[String]:
	var out: Array[String] = []
	if palette != null:
		for key in palette.colors:
			out.append(String(key))
	out.sort()
	return out


## Drops the shared material and mesh of every effect look in `looks` (SceneFxLook or WeaponTrailLook),
## so the next spawn builds them again from the edited numbers. Anything else in the list is ignored.
static func drop_caches(looks: Array) -> void:
	for res in looks:
		if res is SceneFxLook:
			(res as SceneFxLook).drop_runtime()
		elif res is WeaponTrailLook:
			(res as WeaponTrailLook).drop_runtime()
