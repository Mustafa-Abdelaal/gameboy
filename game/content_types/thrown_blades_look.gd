class_name ThrownBladesLook
extends Resource
## Thrown swords (ThrownBlades): each is the real weapon model with the afterimage its own blade draws, and behind
## them the deep sky the throw happens in. Files live beside the move's effects. Presentation only.

@export var blades: Array[ThrownBlade] = []
## A FxPreset look with BLADE layers; its layers run as long as the sword flies.
@export var afterimage: SceneFxLook
@export var palette: SceneFxPalette
## Longer (above 1) or shorter trail than the afterimage's own.
@export var trail_scale: float = 1.0  # tune-ok
@export_group("Sky")
## Seconds after the schedule starts that the sky is there: from, to. Both zero = no sky.
@export var sky_seconds: Vector2 = Vector2.ZERO
## Seconds it takes to go at its end.
@export var sky_fade: float = 0.15  # tune-ok
@export var sky_shader: Shader
@export var sky_top: Color = Color(0.01, 0.03, 0.12)  # tune-ok
@export var sky_low: Color = Color(0.03, 0.1, 0.3)  # tune-ok
@export var sky_floor: Color = Color(0.0, 0.01, 0.05)  # tune-ok
@export var sky_stars: float = 0.6  # tune-ok
## Metres round the thrower.
@export var sky_radius: float = 40.0  # tune-ok
