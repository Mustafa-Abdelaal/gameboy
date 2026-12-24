class_name CameraShot
extends Resource
## One named camera framing (spec 07 job 4): files in content/presentation/camera/. The camera
## director blends from the current shot to this one over `blend_time` with `ease`.
## Framing is worked out by BattleCamera.frame: the camera stands `back` metres behind the unit
## it follows (looking down the line to what it faces), `height` up and `side` to its right, and
## looks `look_share` of the way along that line, `look_height` up.

## How a blend into this shot is eased.
## SPRING: the director glides there as a critically damped spring that keeps the camera's speed
## (`blend_time` = the time it takes to all but arrive). CUBIC_IN: starts slowly and ends fast, into a cut or a blow.
enum Ease { LINEAR, QUAD_IN_OUT, CUBIC_OUT, EXPO_OUT, BACK_OUT, SINE_IN_OUT, SPRING, CUBIC_IN }
## Whose body height scales a framing: nobody, the actor, the target in view, or the tallest of them.
enum SizeFrom { NONE, ACTOR, FOCUS, TALLEST }

## A spring's stiffness x blend_time: 98% of the way there when the blend time is up.
const SPRING_SETTLE := 5.8  # tune-ok

@export var back: float
@export var height: float
@export var side: float
## 0 = look at the unit followed, 1 = look at what it faces.
@export var look_share: float
@export var look_height: float
## With a target in view: the look point slides `focus_share` (0..1) toward it, and the camera
## pushes `push` metres along the view.
@export var push: float
@export var focus_share: float
## Camera tilt around the view axis in degrees (a Dutch angle). Positive = clockwise on screen.
@export var roll_degrees: float
@export var fov: float
## Breathing drift of this shot: how far it floats (metres), how far it rocks (degrees) and the
## seconds one cycle takes. A period of 0 = no drift of its own, the rig's breathing sway is used.
@export var drift_distance: float
@export var drift_roll: float
@export var drift_period: float
## Seconds to blend into this shot (0 = cut).
@export var blend_time: float
@export var ease: Ease = Ease.QUAD_IN_OUT
## On: while this shot is current the units it frames are followed where they stand now.
@export var track_live := false
## Whose height scales back, side, height, look_height and push (CameraRig.size_scale).
@export var size_from: SizeFrom = SizeFrom.NONE


## The eased share (0..1) of a blend that is `t` (0..1) done.
func eased(t: float) -> float:
	return ease_value(ease, t)


## The one easing maths: shared by CameraShot blends and CameraKey legs.
static func ease_value(kind: Ease, t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	match kind:
		Ease.QUAD_IN_OUT:
			return t * t * 2.0 if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 2.0) / 2.0  # tune-ok
		Ease.CUBIC_OUT:
			return 1.0 - pow(1.0 - t, 3.0)  # tune-ok
		Ease.EXPO_OUT:
			return 1.0 if t >= 1.0 else 1.0 - pow(2.0, -10.0 * t)  # tune-ok
		Ease.BACK_OUT:
			var c := 1.70158  # tune-ok
			return 1.0 + (c + 1.0) * pow(t - 1.0, 3.0) + c * pow(t - 1.0, 2.0)  # tune-ok
		Ease.SINE_IN_OUT:
			return -(cos(PI * t) - 1.0) / 2.0  # tune-ok
		Ease.SPRING:  # the spring's curve from rest, stretched to end exactly on 1
			var left := (1.0 + SPRING_SETTLE * t) * exp(-SPRING_SETTLE * t)
			return (1.0 - left) / (1.0 - (1.0 + SPRING_SETTLE) * exp(-SPRING_SETTLE))
		Ease.CUBIC_IN:
			return t * t * t
	return t


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if back <= 0.0 or fov <= 0.0 or fov >= 170.0:  # tune-ok
		out.append("camera shot: back must be above 0 and fov between 0 and 170")
	if blend_time < 0.0:
		out.append("camera shot: blend_time must not be negative")
	if look_share < 0.0 or look_share > 1.0 or focus_share < 0.0 or focus_share > 1.0:
		out.append("camera shot: look_share and focus_share must be between 0 and 1")
	if drift_distance < 0.0 or drift_roll < 0.0 or drift_period < 0.0:
		out.append("camera shot: drift numbers must not be negative")
	if absf(roll_degrees) > 45.0:  # tune-ok
		out.append("camera shot: roll_degrees beyond 45 is not a camera tilt")
	return out
