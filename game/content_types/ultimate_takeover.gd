class_name UltimateTakeover
extends Resource
## The look of the screen takeover of a hero's ultimate (the `takeover` cue): the dark the stage blends
## to, the gold spotlight that lands on the hero and the wipe that crosses the screen. The dim around the
## hero, the speed lines and the banner stay in vfx.tres (the overlay and banner cues); how much the
## music dips is in audio.tres. Presentation only.

@export var id: StringName
## The dark. Its own blend_in_seconds and blend_out_seconds time the change.
@export var lighting: LightingPreset
## The panel with the hero's face (null = none).
@export var face_cutin: FaceCutin

@export_group("Spotlight")
## Colour of the lamp that lights the hero, and its strength (0 = no lamp, only the beam).
@export var spot_color: Color
@export var spot_energy: float
## Height of the lamp above the hero's feet, and the radius of its circle on the floor.
@export var spot_height: float
@export var spot_radius: float
## The visible cone of light (alpha = strength) and the radius it starts with at the lamp.
@export var beam_color: Color
@export var beam_top_radius: float
## The pool of light on the floor (alpha = strength).
@export var pool_color: Color
## Share of the pool's radius where its soft edge starts (0 = soft from the centre, below 1).
@export var pool_soft_start: float
## Brightness of the cone at the lamp, as a share of its brightness at the floor.
@export var beam_top_strength: float
## Seconds from the start until the light drops, how long the drop takes, and how long it fades out.
@export var land_delay: float
@export var land_seconds: float
@export var fade_seconds: float

@export_group("Lamps that follow the hero")
## Two lamps that stay with her body wherever a path takes it, aimed at her chest. The front one keeps the
## face readable (skin keeps its own colour when the lamp is nearly white), the back one draws a coloured
## edge on hair and outline. Energy 0 = no lamp. `at`: metres to her right, up from her feet, and forward.
## The stage's own rim light can't do this: the toon skin takes a coloured sun on every side of the body.
@export var front_light_color := Color.WHITE
@export var front_light_energy: float
@export var front_light_at: Vector3
@export var back_light_color := Color.WHITE
@export var back_light_energy: float
@export var back_light_at: Vector3
## Height of the point both lamps aim at, in metres over her feet.
@export var lamps_aim_height: float

@export_group("Wipe")
@export var wipe_color: Color
@export var wipe_edge_color: Color
## Seconds the band takes to cross the screen.
@export var wipe_seconds: float
## Width of the band and of each of its two bright edges, as shares of the screen's width.
@export var wipe_width: float
@export var wipe_edge_width: float
## How far the band leans: the sideways offset from top to bottom, as a share of the screen's width.
@export var wipe_slant: float

@export_group("Pace")
## A hero's ultimate plays in full the first time in a battle; after that it is sped up to last about
## this many seconds.
@export var short_seconds: float
## How many times as fast the rest of an ultimate runs after the skip button.
@export var skip_rate: float
## Time factor of a target from the moment the ultimate hits it until the ultimate is over (1 = none).
@export var target_slow_factor: float
