class_name LightingPreset
extends Resource
## One look of the battle's light: ambient, key (sun) and rim light, exposure, glow, saturation,
## sky and floor brightness. Numbers only, so two presets can be blended (`LightingPreset.mix`).
## Each stage names its own (StageData.lighting); special looks such as the ultimate's live
## beside them in content/lighting/. LightingDirector (game/battle/) is the only code that puts a
## preset on the screen, and so the only owner of glow. Presentation only.

@export var id: StringName

@export_group("Ambient")
@export var ambient_color: Color = Color(0.6, 0.6, 0.7)  # tune-ok
@export_range(0.0, 3.0, 0.01) var ambient_energy: float = 0.5  # tune-ok
## Brightness of the sky behind the fighters (1 = as drawn by the stage).
@export_range(0.0, 3.0, 0.01) var sky_energy: float = 1.0  # tune-ok

@export_group("Key light (sun)")
@export var key_color: Color = Color.WHITE
@export_range(0.0, 4.0, 0.01) var key_energy: float = 1.0  # tune-ok
## Direction as a turn in degrees: x = how steeply it points down (negative), y = around.
@export var key_angle_degrees: Vector2 = Vector2(-50, -30)  # tune-ok

@export_group("Rim light")
## A second light from the far side that outlines characters against the floor (energy 0 = none).
@export var rim_color: Color = Color(0.5, 0.8, 0.9)  # tune-ok
@export_range(0.0, 4.0, 0.01) var rim_energy: float = 0.0  # tune-ok
@export var rim_angle_degrees: Vector2 = Vector2(-25, 160)  # tune-ok
## How much of the rim light also falls on whole surfaces (bodies, floor). 1 = all of it. 0 = it only draws the bright
## edge line round the fighters, so a coloured rim never stains the skin.
@export_range(0.0, 1.0, 0.01) var rim_on_surfaces: float = 1.0  # tune-ok
## Shine of the rim light. 0 = none, so the floor gets no white streak.
@export_range(0.0, 1.0, 0.01) var rim_specular: float = 0.0  # tune-ok

@export_group("Tonemap and colour")
## Overall brightness before the tonemap (1 = unchanged).
@export_range(0.0, 3.0, 0.01) var exposure: float = 1.0  # tune-ok
## AgX only: the brightness that maps to pure white.
@export_range(1.0, 32.0, 0.1) var agx_white: float = 16.29  # tune-ok
## AgX only: punch of the mid tones (1 = flat).
@export_range(0.5, 2.5, 0.01) var agx_contrast: float = 1.25  # tune-ok
## 1 = unchanged, 0 = grey, above 1 = richer.
@export_range(0.0, 2.0, 0.01) var saturation: float = 1.0  # tune-ok

@export_group("Glow")
## Bloom on bright and glowing things (0 = off). The only place glow is set.
@export_range(0.0, 2.0, 0.01) var glow_intensity: float = 0.6  # tune-ok
@export_range(0.0, 2.0, 0.01) var glow_strength: float = 0.9  # tune-ok
@export_range(0.0, 1.0, 0.01) var glow_bloom: float = 0.06  # tune-ok
## Only colours brighter than this glow.
@export_range(0.0, 4.0, 0.01) var glow_hdr_threshold: float = 1.0  # tune-ok

@export_group("Floor")
## The floor lights up with its own colour by this much (0 = plain floor).
@export_range(0.0, 3.0, 0.01) var floor_glow: float = 0.0  # tune-ok

@export_group("Blending")
## Seconds to blend INTO this look and back OUT of it, when something plays it (the ultimate).
@export_range(0.0, 5.0, 0.01) var blend_in_seconds: float = 0.3  # tune-ok
@export_range(0.0, 5.0, 0.01) var blend_out_seconds: float = 0.4  # tune-ok

## The fields that blend: name and kind. Everything but `id` and the two blend times.
const BLENDED: Array[StringName] = [
	&"ambient_color", &"ambient_energy", &"sky_energy", &"key_color", &"key_energy", &"key_angle_degrees",
	&"rim_color", &"rim_energy", &"rim_angle_degrees", &"rim_specular", &"rim_on_surfaces", &"exposure", &"agx_white",
	&"agx_contrast", &"saturation", &"glow_intensity", &"glow_strength", &"glow_bloom",
	&"glow_hdr_threshold", &"floor_glow",
]


## A new preset between `a` (t = 0) and `b` (t = 1). Angles blend as plain numbers: the presets
## are written so the short way round is the straight line. t = 0 and t = 1 give exact copies.
static func mix(a: LightingPreset, b: LightingPreset, t: float) -> LightingPreset:
	var out := LightingPreset.new()
	out.id = &"blend"
	out.blend_in_seconds = b.blend_in_seconds
	out.blend_out_seconds = b.blend_out_seconds
	var source: LightingPreset = a if t <= 0.0 else b if t >= 1.0 else null
	for field in BLENDED:
		out.set(field, source.get(field) if source != null else _lerp(a.get(field), b.get(field), t))
	return out


## Copies every blended field of `other` into this preset.
func copy_from(other: LightingPreset) -> void:
	for field in BLENDED:
		set(field, other.get(field))


static func _lerp(x: Variant, y: Variant, t: float) -> Variant:
	if x is Color:
		return (x as Color).lerp(y, t)
	if x is Vector2:
		return (x as Vector2).lerp(y, t)
	return lerpf(x, y, t)


## The picture's tone in one go, for an effect that borrows the stage's look for a moment (it hands the preset to the
## LightingDirector, which alone writes to the screen).
func set_tone(white: float, contrast: float, colour: float, glow_threshold: float) -> void:
	agx_white = white
	agx_contrast = contrast
	saturation = colour
	glow_hdr_threshold = glow_threshold
