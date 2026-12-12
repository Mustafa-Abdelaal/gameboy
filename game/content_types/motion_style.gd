class_name MotionStyle
extends Resource
## How a model without a skeleton moves (see game/battle/placeholder_motion.gd):
## idle bob, wind-up and strike, hit recoil, defeat. Presentation only.

enum Defeat { TOPPLE, SHRINK }

@export var id: StringName
@export_group("Idle")
@export var bob_height: float = 0.05  # tune-ok
@export var bob_speed: float = 2.0  # tune-ok
## Breathing: how much the height swells and shrinks (0.03 = 3 percent).
@export var breathe: float = 0.03  # tune-ok
@export_group("Attack")
@export var windup_time: float = 0.12  # tune-ok
@export var strike_time: float = 0.1  # tune-ok
## How far the body pulls back, and how much it squashes, during the wind-up.
@export var windup_back: float = 0.25  # tune-ok
@export var windup_squash: float = 0.15  # tune-ok
## How much it stretches forward on the strike (0.2 = 20 percent longer).
@export var strike_stretch: float = 0.2  # tune-ok
## Hop height during the strike.
@export var strike_hop: float = 0.0
@export_group("Hit")
@export var recoil_distance: float = 0.3  # tune-ok
@export var recoil_tilt_degrees: float = 12.0  # tune-ok
@export var recoil_time: float = 0.18  # tune-ok
@export_group("Defeat")
@export var defeat: Defeat = Defeat.TOPPLE
@export var defeat_time: float = 0.6  # tune-ok
@export var dust_color: Color = Color(0.55, 0.5, 0.42, 0.8)  # tune-ok
