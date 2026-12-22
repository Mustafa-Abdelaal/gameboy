class_name EffectStyle
extends Resource
## How one kind of attack looks on screen: flashes, tracers, sparks, shake.
## Presentation only. One .tres per style under content/presentation/styles/.
## A skin names its style (and can name a different one for a single move).

enum Kind {
	GUN,    ## muzzle flash, tracer, impact sparks
	SLASH,  ## crescent sweep on the target
	BITE,   ## quick small crescent, sparks
	SLAM,   ## impact flash, sparks, small ground ring
	STOMP,  ## ground ring shockwave and dust
	SPIT,   ## a glob flies from the attacker to the target
}

@export var id: StringName
@export var kind: Kind = Kind.GUN
@export var color: Color = Color(1, 0.8, 0.3, 1)  # tune-ok
## Hot center color of flashes and tracers.
@export var core_color: Color = Color(1, 1, 1, 1)
## Share of the way to the target the attacker steps in. Negative: use the config's lunge_fraction.
@export var lunge_fraction: float = -1.0

@export_group("Size of a hit")
## Multiplier on a crit, a heavy move and an ultimate hit (effect size and shake).
@export var crit_scale: float = 1.4  # tune-ok
@export var heavy_scale: float = 1.5  # tune-ok
@export var ultimate_scale: float = 2.0  # tune-ok

@export_group("Flash and tracer")
@export var flash_size: float = 0.5  # tune-ok
@export var flash_time: float = 0.08  # tune-ok
@export var light_energy: float = 3.0  # tune-ok
@export var tracer_width: float = 0.04  # tune-ok
@export var tracer_time: float = 0.07  # tune-ok
@export var slash_size: float = 1.4  # tune-ok
@export var slash_time: float = 0.16  # tune-ok

@export_group("Particles")
@export var spark_count: int = 10  # tune-ok
@export var spark_speed: float = 4.0  # tune-ok
@export var spark_size: float = 0.06  # tune-ok
@export var spark_time: float = 0.35  # tune-ok
@export var dust_count: int = 10  # tune-ok

@export_group("Rings and globs")
@export var ring_radius: float = 1.4  # tune-ok
@export var ring_time: float = 0.35  # tune-ok
@export var glob_size: float = 0.22  # tune-ok
@export var glob_arc_height: float = 1.0
@export var glob_time: float = 0.35  # tune-ok

@export_group("Own effect scene")
## Optional scene played on the target's chest at every hit of this style, on top of the kind's
## own effects (e.g. assets/effects/welt/welt_basic_hit.tscn). Empty = nothing extra.
@export var hit_scene: PackedScene
## Size multiplier of that scene.
@export var hit_scene_scale: float = 1.0
## The hit is only `hit_scene` (and the shake): none of the kind's flash, star, rings or dust. For named
## set-piece effects (a gathering core, a lattice over the enemies).
@export var scene_only: bool = false
## The shared element spark under a landed hit (a small shape in the hero's element colour). Off for a
## move whose own hit scene already says where it landed.
@export var element_spark: bool = true

@export_group("Shake")
## Camera shake size of a normal hit (times the size multiplier); the rig's legacy_trauma_scale turns it into trauma.
@export var shake: float = 0.03  # tune-ok

@export_group("Ultimate name card")
## Empty = the hero's name on the tilted band (the shared look). Filled = a caption card: this title in plain
## text with a thin bar under it, placed by the numbers below (Welt: "Synthetic Black Hole", like the demo).
@export var banner_title: String = ""
@export var banner_caption_font_size: int = 54  # tune-ok
## Where the caption's left end and its bottom bar sit, and the bar's width, as shares of the screen.
@export var banner_caption_position: Vector2 = Vector2(0.64, 0.74)  # tune-ok
@export var banner_caption_width: float = 0.25  # tune-ok
@export var banner_caption_bar_height: float = 8.0  # tune-ok
@export var banner_caption_bar_color: Color = Color(1, 1, 1, 0.9)  # tune-ok
## The coloured part of the bar, and the share of the bar's width it fills.
@export var banner_caption_fill_color: Color = Color(1, 0.6, 0.12, 1)  # tune-ok
@export_range(0.0, 1.0) var banner_caption_fill_share: float = 0.5  # tune-ok

@export_group("Ultimate")
@export var ult_flash_alpha: float = 0.35  # tune-ok
@export var ult_flash_time: float = 0.25  # tune-ok
@export var ult_ring_radius: float = 2.2  # tune-ok
@export var ult_ring_time: float = 0.5  # tune-ok
@export var ult_glow_time: float = 0.6  # tune-ok
@export var ult_shake: float = 0.08  # tune-ok
