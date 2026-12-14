class_name LightingPreset
extends Resource
## Numbers only, so two presets can be blended (result 09 section 4). Trimmed for this test.
@export var ambient_color := Color(0.10, 0.11, 0.14)
@export var ambient_energy := 1.0
@export var sky_energy := 1.0
@export var key_color := Color(0.85, 0.88, 1.0)
@export var key_energy := 1.2
@export var key_angle := Vector2(-50, -30)
@export var rim_color := Color(0.65, 0.85, 1.0)
@export var rim_energy := 2.0
@export var rim_angle := Vector2(-20, 160)
@export var exposure := 1.0
@export var agx_contrast := 1.35
@export var glow_intensity := 0.8
@export var glow_threshold := 1.0
@export var saturation := 1.0
@export_group("Fog")
@export var fog_color := Color(0.05, 0.06, 0.08)
@export var fog_density := 0.0
@export var fog_sky_affect := 0.0
@export var fog_height := -1.0
@export var fog_height_density := 0.0
@export var floor_emission := 1.0
