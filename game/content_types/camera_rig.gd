class_name CameraRig
extends Resource
## The battle camera's named shots plus the numbers of its layers (spec 07 job 4):
## content/presentation/camera/camera_rig.tres. Code asks for a shot by name (`shot()`), a cue for a move (`move()`).

## The shots the code asks for by name (camera_director.gd, cue_player.gd); validate() requires them.
## Any other shot in `shots` is free for a camera_shot cue or a move's return_shot to name.
const IDLE_NAME := &"idle"  # in cues and return_shot: the rig's idle shot, whichever it is
const REQUIRED_SHOTS: Array[StringName] = [&"overview", &"actor_idle", &"target_pick", &"attack_track", &"enemy_turn"]

## Every named shot (overview, actor_idle, target_pick, attack_track, contact_punch, enemy_turn, ...).
@export var shots: Dictionary[StringName, CameraShot]
## Every named camera move a camera_move cue may play (content/presentation/camera/moves/).
@export var moves: Dictionary[StringName, CameraMove]
## Which shot a hero's idle turn (waiting for orders) uses: the name of one of `shots`.
@export var idle_shot: StringName = &"actor_idle"
@export_group("Glides")
## A glide that would move the camera further than this (metres) or turn it more than this
## (degrees) is a cut instead.
@export var glide_max_metres: float
@export var glide_max_degrees: float
@export_group("Framing by size")
## A shot with size_from scales by the framed fighter's height / reference_height (metres),
## kept between size_scale_min and size_scale_max.
@export var reference_height: float
@export var size_scale_min: float
@export var size_scale_max: float
## Head height (metres, before size scaling) for a `from_head` key when the model has no head bone.
@export var head_fallback_height: float
## A move with fits_tall_targets backs off by the target's height / tall_target_height (metres) when the target is
## taller than that, at most tall_target_max times as far.
@export var tall_target_height: float
@export var tall_target_max: float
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
@export_group("Battle moments")
## The moves (names in `moves`) the battle plays when an enemy's layers break, when the last enemy of
## a wave falls, when a wave arrives and when the fight is won. Empty = no move for that moment.
@export var stagger_move: StringName
@export var kill_move: StringName
@export var wave_move: StringName
@export var victory_move: StringName
## Played instead of `wave_move` for a fight's first wave, while everyone makes their entrance.
@export var opening_move: StringName
## Played instead of `wave_move` when a boss arrives in the same arena; TARGET is the boss.
@export var boss_move: StringName
## The field-of-view jolt (degrees, negative = tighter) of a fall that does not end the wave, and the
## seconds it takes to settle.
@export var kill_fov_kick: float
@export var kill_fov_time: float
## Seconds the victory move runs before the end panel comes in.
@export var victory_panel_delay: float
## For the victory picture only, the living heroes stand side by side facing the camera: metres between two
## neighbours (0 = they keep their battle places), and metres each step away from the middle stands further back.
@export var victory_spacing: float
@export var victory_step_back: float


## The shot called `shot_name` (IDLE_NAME = whatever idle_shot names), or null when the rig has none.
func shot(shot_name: StringName) -> CameraShot:
	return shots.get(idle_shot if shot_name == IDLE_NAME else shot_name)


## How much to scale a framing of a fighter `height` metres tall.
func size_scale(height: float) -> float:
	if height <= 0.0 or reference_height <= 0.0:
		return 1.0
	return clampf(height / reference_height, size_scale_min, size_scale_max)


## How many times as far a camera that fits tall targets stands for a target `height` metres tall (1 = as written).
func tall_pull(height: float) -> float:
	if tall_target_height <= 0.0:
		return 1.0
	return clampf(height / tall_target_height, 1.0, maxf(tall_target_max, 1.0))


## The move called `move_name`, or null when the rig has none.
func move(move_name: StringName) -> CameraMove:
	return moves.get(move_name)


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for n in REQUIRED_SHOTS:
		if shot(n) == null:
			out.append("camera rig: shot %s is missing" % n)
	for n in shots:
		var s: CameraShot = shots[n]
		if s == null:
			out.append("camera rig: shot %s is empty" % n)
			continue
		for p in s.validate():
			out.append("camera rig shot %s: %s" % [n, p])
		if absf(s.roll_degrees) > max_total_roll_degrees:
			out.append("camera rig shot %s: roll_degrees %s is past max_total_roll_degrees %s, so it would be cut" % [n, s.roll_degrees, max_total_roll_degrees])
	for n in moves:
		var m: CameraMove = moves[n]
		if m == null:
			out.append("camera rig: move %s is empty" % n)
			continue
		for p in m.validate():
			out.append("camera rig move %s: %s" % [n, p])
		if m.return_shot != &"" and shot(m.return_shot) == null:
			out.append("camera rig move %s: return_shot '%s' is not a shot of the rig (known: %s)" % [n, m.return_shot, shots.keys()])
		for key in m.keys:
			if key != null and absf(key.roll_degrees) > max_total_roll_degrees:
				out.append("camera rig move %s: roll_degrees %s is past max_total_roll_degrees %s, so it would be cut" % [n, key.roll_degrees, max_total_roll_degrees])
	if idle_shot != &"" and shot(idle_shot) == null:
		out.append("camera rig: idle_shot '%s' is not a shot of the rig" % idle_shot)
	if glide_max_metres <= 0.0 or glide_max_degrees <= 0.0:
		out.append("camera rig: glide_max_metres and glide_max_degrees must be above 0")
	if reference_height <= 0.0 or size_scale_min <= 0.0 or size_scale_max < size_scale_min:
		out.append("camera rig: reference_height and size_scale_min must be above 0, size_scale_max at least size_scale_min")
	if head_fallback_height <= 0.0:
		out.append("camera rig: head_fallback_height must be above 0")
	if tall_target_height <= 0.0 or tall_target_max < 1.0:
		out.append("camera rig: tall_target_height must be above 0, tall_target_max at least 1")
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
	for n: StringName in [stagger_move, kill_move, wave_move, victory_move, boss_move, opening_move]:
		if n != &"" and move(n) == null:
			out.append("camera rig: battle moment move '%s' is not a move of the rig" % n)
	if victory_spacing < 0.0 or victory_step_back < 0.0:
		out.append("camera rig: victory_spacing and victory_step_back must not be negative")
	if kill_fov_time < 0.0 or victory_panel_delay < 0.0:
		out.append("camera rig: kill_fov_time and victory_panel_delay must not be negative")
	return out
