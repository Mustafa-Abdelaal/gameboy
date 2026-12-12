class_name MotionSmoothing
extends Resource
## How smooth character motion looks in battle: clip blend times per kind of transition,
## track interpolation, and the easing, anticipation and hit-stop of procedural moves.
## One file: content/animation_map/motion_smoothing.tres. Look only, never rules.

@export var id: StringName = &"motion_smoothing"

@export_group("Clip blending (seconds)")
## Blend used when no specific one below applies.
@export var blend_default: float
## Blend into an attack or ultimate clip.
@export var blend_to_attack: float
## Blend into a hit reaction (short, so the hit reads).
@export var blend_to_hit: float
## Blend back into idle after any one-shot clip (the settle).
@export var blend_to_idle: float
## Blend into a defeat clip.
@export var blend_to_defeat: float

@export_group("Track interpolation")
## Upgrade stepped (nearest) and linear tracks of every clip to this: 0 = leave as imported,
## 1 = linear, 2 = cubic (smooth curves through sparse keys).
@export_range(0, 2) var track_interpolation: int  # tune-ok
## Turn rotation/position/scale tracks that are stepped into smooth ones even when
## track_interpolation is 0 (stepped tracks are never wanted for a body).
@export var fix_stepped_tracks: bool

@export_group("Lunges and returns")
## Pull-back before a lunge, as a share of the lunge distance (0 = none).
@export var anticipation_distance: float
## Seconds of the pull-back.
@export var anticipation_time: float
## Lunge arrival: true = slight overshoot then settle (back easing), false = plain ease-out.
@export var arrive_overshoot: bool
## Return to the home spot: true = ease in and out, false = ease out.
@export var return_ease_in_out: bool

@export_group("Hit-stop")
## A hit of this tier or heavier freezes the target's clip briefly (-1 = never).
@export var hit_stop_min_tier: int
## Seconds of the freeze.
@export var hit_stop_time: float


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for v in [blend_default, blend_to_attack, blend_to_hit, blend_to_idle, blend_to_defeat, anticipation_distance, anticipation_time, hit_stop_time]:
		if v < 0.0:
			out.append("motion smoothing %s: a time or distance is negative" % id)
			break
	if track_interpolation < 0 or track_interpolation > 2:  # tune-ok
		out.append("motion smoothing %s: track_interpolation must be 0, 1 or 2" % id)
	if anticipation_distance > 0.0 and anticipation_time <= 0.0:
		out.append("motion smoothing %s: anticipation_distance needs anticipation_time above 0" % id)
	return out


## Blend time for a clip kind (idle, attack, ultimate, hit, defeat, anything else = default).
func blend_for(kind: StringName) -> float:
	match kind:
		&"attack", &"ultimate": return blend_to_attack
		&"hit": return blend_to_hit
		&"idle": return blend_to_idle
		&"defeat": return blend_to_defeat
	return blend_default


## Upgrades the interpolation of the tracks of `anim` as configured. Safe to run twice.
func smooth_animation(anim: Animation) -> void:
	if track_interpolation == 0 and not fix_stepped_tracks:
		return
	for i in anim.get_track_count():
		var type := anim.track_get_type(i)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D and type != Animation.TYPE_SCALE_3D:
			continue
		var current := anim.track_get_interpolation_type(i)
		if track_interpolation > 0:
			if current < track_interpolation:
				anim.track_set_interpolation_type(i, track_interpolation as Animation.InterpolationType)
		elif current == Animation.INTERPOLATION_NEAREST:
			anim.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
