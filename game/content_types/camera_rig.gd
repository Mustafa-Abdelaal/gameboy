class_name CameraRig
extends Resource
## The battle camera's named shots plus the numbers of its layers (spec 07 job 4):
## content/presentation/camera/camera_rig.tres. Code asks for a shot by name (`shot()`).

## The shot names a move timeline's camera_shot cue may use.
const SHOT_NAMES: Array[StringName] = [&"overview", &"actor_idle", &"target_pick", &"attack_track", &"contact_punch", &"enemy_turn"]

@export var overview: CameraShot
@export var actor_idle: CameraShot
@export var target_pick: CameraShot
@export var attack_track: CameraShot
@export var contact_punch: CameraShot
@export var enemy_turn: CameraShot
@export_group("Breathing sway")
## How far the camera drifts (metres), how far it rocks (degrees) and how fast (cycles per second).
@export var sway_distance: float
@export var sway_roll: float
@export var sway_speed: float
@export_group("Shake")
## Cycles per second of a shake whose caller gave no frequency (old effects).
@export var shake_default_frequency: float
## The old hit-effect shakes and camera punches (EffectStyle, VfxConfig) were sized for a frustum
## offset; this turns their numbers into metres of camera shake.
@export var legacy_shake_scale: float
## A shake dies out as (1 - age/time) to this power: higher = fades faster.
@export var shake_decay_power: float
@export_group("Field of view kick")
## Seconds a camera punch's field-of-view tightening takes to settle back.
@export var fov_settle_time: float


func shot(shot_name: StringName) -> CameraShot:
	match shot_name:
		&"overview":
			return overview
		&"actor_idle":
			return actor_idle
		&"target_pick":
			return target_pick
		&"attack_track":
			return attack_track
		&"contact_punch":
			return contact_punch
		&"enemy_turn":
			return enemy_turn
	return null


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for n in SHOT_NAMES:
		var s := shot(n)
		if s == null:
			out.append("camera rig: shot %s is missing" % n)
		else:
			for p in s.validate():
				out.append("camera rig shot %s: %s" % [n, p])
	if sway_distance < 0.0 or sway_roll < 0.0 or sway_speed < 0.0:
		out.append("camera rig: sway numbers must not be negative")
	if shake_default_frequency <= 0.0 or shake_decay_power < 1.0 or legacy_shake_scale <= 0.0 or fov_settle_time <= 0.0:
		out.append("camera rig: shake_default_frequency and fov_settle_time must be above 0, shake_decay_power at least 1")
	return out
