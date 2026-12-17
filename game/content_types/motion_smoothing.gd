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

@export_group("Clip switch fade (inertialization)")
## true = every clip switch is instant (the cross-fade blends above are not used) and the
## difference between the pose shown last frame and the new clip's pose fades away instead, so
## the new clip reacts at once and hands do not teleport. Clip timing (hit marks) is unchanged.
@export var inertialize: bool
## Shortest fade, in seconds, for poses that are almost the same.
@export var inertia_fade_min: float
## Longest fade, in seconds, however far apart the poses are.
@export var inertia_fade_max: float
## Extra fade seconds per metre of the gap: the farthest any bone (a hand, a weapon tip) is
## between the old and the new pose. Far-apart poses fade longer.
@export var inertia_fade_per_metre: float
## Shortest fade, in seconds, when a move settles back into idle (the settle is not time-critical,
## so it may be softer than the start of a move).
@export var inertia_settle_min: float
## Shape of the fade: 1 = even, higher = most of the gap goes in the first frames and the end
## settles gently (the share left after a part x of the fade is (1 - x) to this power).
@export var inertia_fade_power: float
## Test limit (not used by the game): the most a hand, elbow or head may move in one 1/60 s frame
## beyond the clip's own motion, around an idle-to-move or move-to-idle switch, in metres
## (tests/unit/animation/test_clip_switch_fade.gd).
@export var switch_jump_limit: float


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for v in [blend_default, blend_to_attack, blend_to_hit, blend_to_idle, blend_to_defeat, anticipation_distance, anticipation_time]:
		if v < 0.0:
			out.append("motion smoothing %s: a time or distance is negative" % id)
			break
	if track_interpolation < 0 or track_interpolation > 2:  # tune-ok
		out.append("motion smoothing %s: track_interpolation must be 0, 1 or 2" % id)
	if anticipation_distance > 0.0 and anticipation_time <= 0.0:
		out.append("motion smoothing %s: anticipation_distance needs anticipation_time above 0" % id)
	if inertialize:
		if inertia_fade_min <= 0.0 or inertia_fade_max < inertia_fade_min:
			out.append("motion smoothing %s: inertia_fade_min must be above 0 and inertia_fade_max at least as big" % id)
		if inertia_settle_min < 0.0:
			out.append("motion smoothing %s: inertia_settle_min must not be negative" % id)
		if inertia_fade_per_metre < 0.0:
			out.append("motion smoothing %s: inertia_fade_per_metre must not be negative" % id)
		if inertia_fade_power < 1.0:
			out.append("motion smoothing %s: inertia_fade_power must be 1 or more" % id)
	if switch_jump_limit <= 0.0:
		out.append("motion smoothing %s: switch_jump_limit must be above 0" % id)
	return out


## Fade seconds for a switch whose poses are `gap` metres apart (see inertia_fade_per_metre).
## `settle` = the switch is a move settling back into idle (at least inertia_settle_min).
func inertia_fade_time(gap: float, settle := false) -> float:
	var t := clampf(inertia_fade_min + inertia_fade_per_metre * gap, inertia_fade_min, inertia_fade_max)
	return maxf(t, inertia_settle_min) if settle else t


## Share (1 down to 0) of the old-to-new pose difference still shown `elapsed` seconds into a
## fade of `fade_time` seconds. 0 once the fade is over.
func inertia_weight(elapsed: float, fade_time: float) -> float:
	if fade_time <= 0.0 or elapsed >= fade_time:
		return 0.0
	return pow(1.0 - maxf(elapsed, 0.0) / fade_time, inertia_fade_power)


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
