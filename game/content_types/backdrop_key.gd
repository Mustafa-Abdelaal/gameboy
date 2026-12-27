class_name BackdropKey
extends Resource
## One colour step of a MoveBackdrop: how sky, ground and light look at one second of the move's schedule.
## Between two keys everything blends; two keys on the same second are a cut. Presentation only.

## Second of the FxSchedule (0 = the schedule starts).
@export var at: float

@export_group("Sky")
@export var sky_top: Color = Color(0.01, 0.01, 0.04)  # tune-ok
@export var sky_middle: Color = Color(0.03, 0.03, 0.12)  # tune-ok
@export var sky_horizon: Color = Color(0.08, 0.07, 0.2)  # tune-ok
## How strong the stars shine (0 = none).
@export_range(0.0, 3.0, 0.01) var stars: float = 1.0  # tune-ok
## How much of the sky torn clouds cover (0 = clear), their dark colour and the colour of the light in their gaps.
@export_range(0.0, 1.0, 0.01) var clouds: float  # tune-ok
@export var cloud_color: Color = Color(0.02, 0.01, 0.03)  # tune-ok
@export var cloud_light: Color = Color(0.4, 0.3, 0.6)  # tune-ok

@export_group("Ground")
@export var ground: Color = Color(0.01, 0.01, 0.03)  # tune-ok
## A pool of light on the ground: its colour, how wide it is in metres, and where it lies on the line from the
## attacker (0) to the target (1).
@export var pool: Color = Color(0.0, 0.0, 0.0)
@export var pool_metres: float = 6.0  # tune-ok
@export_range(0.0, 1.0, 0.01) var pool_at: float = 1.0  # tune-ok

@export_group("Light")
## What lights the fighters. It replaces the arena's own light completely, so the move looks the same in every arena.
@export var light: LightingPreset

## The fields that blend as they are.
const BLENDED: Array[StringName] = [
	&"sky_top", &"sky_middle", &"sky_horizon", &"stars", &"clouds", &"cloud_color", &"cloud_light",
	&"ground", &"pool", &"pool_metres", &"pool_at",
]


## The look between `a` (t = 0) and `b` (t = 1).
static func mix(a: BackdropKey, b: BackdropKey, t: float) -> BackdropKey:
	var out := BackdropKey.new()
	out.at = lerpf(a.at, b.at, t)
	for field in BLENDED:
		out.set(field, lerp(a.get(field), b.get(field), t))
	out.light = LightingPreset.mix(a.light, b.light, t)
	return out


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if at < 0.0:
		out.append("backdrop key: at must not be negative")
	if light == null:
		out.append("backdrop key at %.2f: it needs a light (a LightingPreset)" % at)
	if pool_metres <= 0.0:
		out.append("backdrop key at %.2f: pool_metres must be above 0" % at)
	return out
