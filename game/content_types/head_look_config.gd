class_name HeadLookConfig
extends Resource
## How a fighter's head turns toward who they are hitting or who is hitting them (HeadLook).
## One file: content/presentation/head_look.tres. Look only, never rules.

@export var id: StringName = &"head_look"
## The head bone's name in a model's skeleton; the first one the skeleton has is used.
## A skeleton with none of them is left alone.
@export var head_bones: Array[StringName]
## Share of the way to the target the head turns (0 = off, 1 = right at it, within the limits).
@export var weight: float
## Farthest the head turns left or right of the body's forward, in degrees.
@export var max_yaw_degrees: float
## Farthest the head tilts up or down, in degrees.
@export var max_pitch_degrees: float
## A target farther than this from the body's forward (behind) is not looked at, in degrees.
@export var give_up_degrees: float
## The same for a head that follows a thing on purpose (a `look` cue: the enemy notices the bomb).
@export var notice_yaw_degrees: float
@export var notice_pitch_degrees: float
## Seconds to turn toward the target.
@export var blend_in: float
## Seconds the head stays turned after the turn.
@export var hold: float
## Seconds to ease back.
@export var blend_out: float
## Life in a held face: the head swings slowly on three sine waves (turn, nod, tilt), at most this many
## degrees each and 2 in all, each wave this many frames (at 60 a second) long.
@export var life_turn_degrees: float
@export var life_nod_degrees: float
@export var life_tilt_degrees: float
@export var life_turn_frames: float
@export var life_nod_frames: float
@export var life_tilt_frames: float
## Seconds the life takes to fade in, and out again on release.
@export var life_fade_seconds: float


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if head_bones.is_empty():
		out.append("head look %s: head_bones is empty" % id)
	if weight < 0.0 or weight > 1.0:
		out.append("head look %s: weight must be between 0 and 1" % id)
	if max_yaw_degrees < 0.0 or max_pitch_degrees < 0.0 or max_yaw_degrees > 90.0 or max_pitch_degrees > 90.0:  # tune-ok
		out.append("head look %s: max_yaw_degrees and max_pitch_degrees must be between 0 and 90" % id)
	if notice_yaw_degrees <= 0.0 or notice_pitch_degrees <= 0.0 or notice_yaw_degrees > 90.0 or notice_pitch_degrees > 90.0:  # tune-ok
		out.append("head look %s: notice_yaw_degrees and notice_pitch_degrees must be above 0 and at most 90" % id)
	if give_up_degrees < max_yaw_degrees or give_up_degrees > 180.0:  # tune-ok
		out.append("head look %s: give_up_degrees must be between max_yaw_degrees and 180" % id)
	if blend_in <= 0.0 or blend_out <= 0.0 or hold < 0.0:
		out.append("head look %s: blend_in and blend_out must be above 0, hold not negative" % id)
	var life := life_turn_degrees + life_nod_degrees + life_tilt_degrees
	if minf(life_turn_degrees, minf(life_nod_degrees, life_tilt_degrees)) < 0.0 or life > 2.0:  # tune-ok
		out.append("head look %s: the life degrees cannot be negative and add up to at most 2" % id)
	if life > 0.0 and (minf(life_turn_frames, minf(life_nod_frames, life_tilt_frames)) <= 0.0 or life_fade_seconds <= 0.0):
		out.append("head look %s: the life frames and life_fade_seconds must be above 0" % id)
	return out
