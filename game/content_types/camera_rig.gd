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
## The shake is one "trauma" value from 0 to 1: hits add to it, it can never go above this.
@export var trauma_max: float
## How much trauma drains away per second of game time.
@export var trauma_drain: float
## The shake's size is trauma to this power (2 = a small shake stays small, a big one bites).
@export var trauma_power: float
## How fast the shake wobbles, in cycles per second.
@export var trauma_frequency: float
## The most the picture tips up and down, turns left and right, and rolls (degrees) at full shake.
@export var shake_max_pitch: float
@export var shake_max_yaw: float
@export var shake_max_roll: float
## The tiny sideways kick that shows which way a blow came from: its size (metres) and how long it
## takes to fade (seconds).
@export var shake_kick_metres: float
@export var shake_kick_time: float
## The most the picture may tilt in total (shot roll + sway + shake), in degrees.
@export var max_total_roll_degrees: float
## The old hit-effect shakes and camera punches (EffectStyle, VfxConfig) were sized as world
## units; this turns one of them into trauma (0..1).
@export var legacy_trauma_scale: float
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
			if absf(s.roll_degrees) > max_total_roll_degrees:
				out.append("camera rig shot %s: roll_degrees %s is past max_total_roll_degrees %s, so it would be cut" % [n, s.roll_degrees, max_total_roll_degrees])
	if sway_distance < 0.0 or sway_roll < 0.0 or sway_speed < 0.0:
		out.append("camera rig: sway numbers must not be negative")
	if trauma_max <= 0.0 or trauma_max > 1.0:
		out.append("camera rig: trauma_max must be above 0 and at most 1")
	if trauma_drain <= 0.0 or trauma_power < 1.0 or trauma_frequency <= 0.0 or legacy_trauma_scale <= 0.0:
		out.append("camera rig: trauma_drain, trauma_frequency and legacy_trauma_scale must be above 0, trauma_power at least 1")
	if shake_max_pitch < 0.0 or shake_max_yaw < 0.0 or shake_max_roll < 0.0 or shake_kick_metres < 0.0 or shake_kick_time < 0.0:
		out.append("camera rig: shake_max_pitch, shake_max_yaw, shake_max_roll, shake_kick_metres and shake_kick_time must not be negative")
	if max_total_roll_degrees <= 0.0:
		out.append("camera rig: max_total_roll_degrees must be above 0")
	if fov_settle_time <= 0.0:
		out.append("camera rig: fov_settle_time must be above 0")
	return out
