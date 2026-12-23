class_name MotionLimits
extends Resource
## The limits of the motion meter (tools/anim/motion_meter.gd, docs/pipeline/motion-meter.md): the
## numbers that decide when a measured fault in a battle move is a FAULT. File:
## content/clip_marks/motion_limits.tres (id `motion_limits`). Look only, never rules.
## No field has a real default here: a missing value is 0 and the validator complains.

@export var id: StringName

## Frames per second of the measuring run (`--fixed-fps` must match it); turns frames into seconds.
@export var fps: int
## Frames before the move starts that are still measured, so the step from idle into the move counts.
@export var lead_frames: int
## Idle seconds measured after the move, the cues and every walk have finished, before the end is read.
@export var settle_seconds: float
## The run is given up after this many seconds (a move that never ends).
@export var max_seconds: float

## Bone jump (tools/anim/bone_jumps.gd): one bone leaves its own smooth path. A fast turn alone is no jump.
## Snap: a one-frame turn above these degrees AND this many times bigger than the frame before and after it.
@export var jump_snap_degrees: float
@export var jump_snap_ratio: float
## Spike: out and back in two frames; the two turns together above these degrees AND this many times what is left of them.
@export var jump_spike_degrees: float
@export var jump_spike_ratio: float
## Judged only while every other bone turns less than these degrees a frame, or less than this share of the jump, within this many frames.
@export var jump_calm_degrees: float
@export var jump_calm_share: float
@export var jump_calm_frames: int
## How many of the worst bones the report lists.
@export var jump_report_count: int

## Foot slide: an ankle is "on the ground" while it is lower than its idle height plus this (metres).
@export var foot_floor_margin_m: float
## A foot on the ground moving faster than this (metres per second, the body's own travel taken off) slides.
@export var max_foot_slide_mps: float
## A slide counts only when it lasts at least this long (seconds).
@export var slide_min_seconds: float

## Hands in the body: an arm point deeper than this inside the body's outer layer (metres, at the
## reference rig's size, scaled by the rig) is a fault. Same layer as tools/anim/body_clearance.gd.
@export var max_inside_depth_m: float

## Home: the hero must end this close (metres) to its home spot.
@export var max_home_distance_m: float

## Dead bones: a main body bone that never turns more than this many degrees over the whole run is dead.
@export var movement_epsilon_degrees: float


## Checks the data; returns one sentence per problem.
func validate() -> Array[String]:
	var out: Array[String] = []
	if fps < 1 or lead_frames < 0 or jump_report_count < 1:
		out.append("motion limits %s: fps must be 1 or more, lead_frames 0 or more, jump_report_count 1 or more" % id)
	if settle_seconds < 0.0 or max_seconds <= settle_seconds:
		out.append("motion limits %s: settle_seconds cannot be negative and max_seconds must be above it" % id)
	if minf(minf(jump_snap_degrees, jump_spike_degrees), minf(jump_calm_degrees, movement_epsilon_degrees)) <= 0.0:
		out.append("motion limits %s: jump_snap_degrees, jump_spike_degrees, jump_calm_degrees and movement_epsilon_degrees must be above 0" % id)
	if jump_snap_ratio <= 1.0 or jump_spike_ratio <= 1.0 or jump_calm_share < 0.0 or jump_calm_frames < 0:
		out.append("motion limits %s: jump_snap_ratio and jump_spike_ratio must be above 1, jump_calm_share and jump_calm_frames 0 or more" % id)
	if foot_floor_margin_m <= 0.0 or max_foot_slide_mps <= 0.0 or slide_min_seconds < 0.0:
		out.append("motion limits %s: foot_floor_margin_m and max_foot_slide_mps must be above 0, slide_min_seconds 0 or more" % id)
	if max_inside_depth_m <= 0.0 or max_home_distance_m <= 0.0:
		out.append("motion limits %s: max_inside_depth_m and max_home_distance_m must be above 0" % id)
	return out
