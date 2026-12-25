class_name StageMotes
extends Resource
## One kind of small speck that floats around a stage (embers, dust, blowing grit). All of them are one MultiMesh, so
## a kind costs one draw call, and their places are worked out on the graphics card. They live in a ring outside the
## battle circle, or (`near_camera`) in a box that goes with the camera. Either way they are drawn behind
## everything in the battle circle. Presentation only. Sub-resource of StageAmbience.

@export var count: int = 0
@export var random_seed: int = 1

@export_group("Where")
## Distance from the arena centre. Not used with `near_camera`.
@export var radius_min: float = 0.0
@export var radius_max: float = 0.0
## Height above the floor. Not used with `near_camera`.
@export var height_min: float = 0.0
@export var height_max: float = 0.0
## True: they float around the camera wherever it goes, in a box this large (meters).
@export var near_camera: bool = false
@export var near_box: Vector3 = Vector3.ZERO
## Closer to the camera than x they are gone, from y on they show in full (meters).
@export var near_fade: Vector2 = Vector2.ZERO

@export_group("Movement")
## Sideways, meters per second: round the arena, or toward `wind_degrees` with `near_camera`.
@export var wind_speed: float = 0.0
@export var wind_degrees: float = 0.0
## Upward, meters per second. Below 0 they sink.
@export var rise_speed: float = 0.0
## Each is slower or faster by up to this share.
@export_range(0.0, 1.0, 0.01) var speed_spread: float = 0.0  # tune-ok
## They wander this far around their path (meters), once around in this many seconds.
@export var sway: float = 0.0
@export var sway_seconds: float = 1.0

@export_group("Look")
## Width in meters. Most are near the small end.
@export var size_min: float = 0.0
@export var size_max: float = 0.0
## Each picks a colour between these two. Alpha = how strong.
@export var color: Color = Color.WHITE
@export var color_2: Color = Color.WHITE
## Brightness. Above 1 it glows.
@export var energy: float = 1.0
## 1 = adds light (an ember), 0 = covers what is behind it (dust).
@export_range(0.0, 1.0, 0.01) var glow: float = 1.0  # tune-ok
## Share of the speck that is soft edge: 1 = soft all the way, less = a flat disc, like a speck out of focus.
@export_range(0.05, 1.0, 0.01) var softness: float = 1.0  # tune-ok
## Length along its flight, in widths (1 = round).
@export var stretch: float = 1.0
## They grow dimmer by up to this share and back, in about this many seconds.
@export_range(0.0, 1.0, 0.01) var twinkle: float = 0.0  # tune-ok
@export var twinkle_seconds: float = 1.0
