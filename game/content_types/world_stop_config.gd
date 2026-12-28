class_name WorldStopConfig
extends Resource
## The look of stopped time (the `world_stop` timeline cue): content/presentation/world_stop.tres.

## How much of the picture's colour goes while time stands still: 0 = none, 1 = black and white.
@export_range(0.0, 1.0) var grey_share: float
## How long the colour takes to drain.
@export var grey_seconds: float
## How long the colour takes to come back when time runs on.
@export var colour_back_seconds: float
## An effect that starts while time stands still opens for a moment and then hangs in the air: this share of its
## own life...
@export_range(0.0, 1.0) var hang_share: float
## ...but never longer than this many seconds.
@export var hang_after_seconds: float


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if grey_share < 0.0 or grey_share > 1.0:
		out.append("grey_share must be 0 to 1")
	if grey_seconds < 0.0 or colour_back_seconds < 0.0:
		out.append("grey_seconds and colour_back_seconds must not be negative")
	if hang_share <= 0.0 or hang_share >= 1.0:
		out.append("hang_share must be between 0 and 1: at 0 an effect hangs unseen, at 1 it is over")
	if hang_after_seconds <= 0.0:
		out.append("hang_after_seconds must be above 0")
	return out
