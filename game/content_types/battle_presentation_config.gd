class_name BattlePresentationConfig
extends Resource
## How the battle scene looks and moves: positions, camera, animation times,
## colors and text sizes. Presentation only: nothing here changes the rules.
## The values live in content/presentation/battle_presentation.tres, so they
## can be tweaked (and hot-reloaded with F9) without touching code.

@export var id: StringName

@export_group("Battle positions")
## Where the middle of the party's line stands.
@export var party_center: Vector3
## Where the middle of the enemies' line stands.
@export var enemy_center: Vector3
## Step from one party slot to the next.
@export var party_slot_spacing: Vector3
## Step from one enemy slot to the next.
@export var enemy_slot_spacing: Vector3

@export_group("Camera")
@export var camera_position: Vector3
## The point the fixed camera looks at.
@export var camera_look_at: Vector3
@export var camera_fov: float

@export_group("Placeholder capsules")
@export var capsule_height: float
@export var capsule_radius: float
## Height above a unit's feet where its name and HP bar are drawn.
@export var status_height: float
## Height above a unit's feet where damage numbers appear.
@export var number_height: float
## Where the visor (the box that shows which way a capsule faces) sits, as a
## share of the capsule's height (0 = feet, 1 = top).
@export var visor_height_share: float
## The visor's width, height and depth, as shares of the capsule's radius.
@export var visor_size_shares: Vector3

@export_group("Timing (seconds)")
## Share of the way to the target the actor travels when it lunges (0 to 1).
@export var lunge_fraction: float
@export var lunge_duration: float
@export var lunge_return_duration: float
@export var hit_flash_duration: float
@export var hp_bar_duration: float
@export var number_float_time: float
@export var defeat_duration: float
## How far a defeated unit sinks into the floor.
@export var defeat_sink_depth: float
## Pause before an enemy acts on its own.
@export var enemy_turn_delay: float
## Short pause after each action so the player can read it.
@export var after_action_pause: float
@export var toast_duration: float
## How much faster everything runs during --autoplay (and in the scene test).
@export var autoplay_time_scale: float

@export_group("Numbers and text")
## How far damage numbers float up, in pixels of the 1920x1080 design size.
@export var number_rise: float
@export var number_font_size: int
@export var crit_font_size: int
@export var number_outline_size: int
## Units shown in the turn-order strip.
@export var turn_preview_count: int

@export_group("Colors")
@export var visor_color: Color
## Capsule color for a unit whose skin is missing.
@export var missing_skin_color: Color
## Turn-order box color for a unit whose skin is missing.
@export var turn_strip_fallback_color: Color
## Outline around damage and heal numbers.
@export var number_outline_color: Color
@export var damage_color: Color
@export var crit_color: Color
@export var heal_color: Color
@export var hit_flash_color: Color
@export var party_hp_color: Color
@export var enemy_hp_color: Color
@export var energy_color: Color
## How much darker than the skin color a turn-order box is (0 to 1), so its text stays readable.
@export var turn_strip_darken: float
@export var bar_background_color: Color
## Ring under the unit whose turn it is.
@export var actor_ring_color: Color
## Ring under units the chosen action can target.
@export var target_ring_color: Color
## Ring under the target that Enter (or Confirm) will hit.
@export var selected_ring_color: Color
@export var victory_color: Color
@export var defeat_color: Color
