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

@export_group("In a move (companion cue)")
## Metres from the enemy's place to where it stops to strike, when its line names none. A big enemy adds its own.
@export var strike_distance: float
## Metres over the enemy's head, and beside or before its hero.
@export var above_height: float
@export var beside_distance: float
## Metres a leap goes up in the middle of its way.
@export var leap_height: float
## How late a rush gets fast: 1 = even speed, 2 = faster and faster.
@export var rush_power: float


## Errors, one sentence each.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if clip_blend < 0.0:
		out.append("companions: clip_blend must not be negative")
	if clear_distance < 0.0 or camera_distance < 0.0:
		out.append("companions: clear_distance and camera_distance must not be negative")
	if clear_again < 1.0 or veil_seconds <= 0.0:
		out.append("companions: clear_again must be 1 or more, veil_seconds above 0")
	if strike_distance <= 0.0 or beside_distance <= 0.0 or above_height < 0.0 or leap_height < 0.0 or rush_power < 1.0:
		out.append("companions: strike_distance and beside_distance must be above 0, above_height and leap_height 0 or more, rush_power 1 or more")
	return out
