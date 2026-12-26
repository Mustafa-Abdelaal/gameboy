class_name CompanionConfig
extends Resource
## What all companions (SkinData.companion, CompanionView) share: content/presentation/companions.tres. Look and timing only,
## never rules.

## Seconds in which it goes over from one clip to the next.
@export var clip_blend: float

@export_group("Out of the cameras' way")
## It dissolves while it hides its hero: while its middle is nearer than this to the line from the camera to the hero's
## chest, in metres, and it stands before them.
@export var clear_distance: float
## Or while the camera is nearer to it than this.
@export var camera_distance: float
## It comes back when it is this many times further away than that, so it does not flicker on the edge.
@export var clear_again: float
## Seconds from solid to gone.
@export var veil_seconds: float


## Errors, one sentence each.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if clip_blend < 0.0:
		out.append("companions: clip_blend must not be negative")
	if clear_distance < 0.0 or camera_distance < 0.0:
		out.append("companions: clear_distance and camera_distance must not be negative")
	if clear_again < 1.0 or veil_seconds <= 0.0:
		out.append("companions: clear_again must be 1 or more, veil_seconds above 0")
	return out
