class_name FacePace
extends Resource
## How fast a face changes into one expression, part by part. All numbers are frames at 60 a second.
## Each part waits its delay, then travels to the new face on an S curve. 0 and 0 = there at once.
## Part of a FaceSet (content/presentation/face_expressions.tres); FacePlayer plays it.

@export var lids_travel: int = 0
@export var brows_travel: int = 0
@export var mouth_travel: int = 0
@export var gaze_travel: int = 0
@export var lids_delay: int = 0
@export var brows_delay: int = 0
@export var mouth_delay: int = 0
@export var gaze_delay: int = 0


## Frames to travel for one of FaceSet.PARTS. A channel with no part (&"") changes at once.
func travel_of(part: StringName) -> int:
	match part:
		&"lids": return lids_travel
		&"brows": return brows_travel
		&"mouth": return mouth_travel
		&"gaze": return gaze_travel
	return 0


func delay_of(part: StringName) -> int:
	match part:
		&"lids": return lids_delay
		&"brows": return brows_delay
		&"mouth": return mouth_delay
		&"gaze": return gaze_delay
	return 0


## True when every part is there at once.
func is_cut() -> bool:
	return FaceSet.PARTS.all(func(p: StringName) -> bool: return travel_of(p) == 0 and delay_of(p) == 0)


func validate() -> Array[String]:
	var out: Array[String] = []
	for part in FaceSet.PARTS:
		if travel_of(part) < 0 or delay_of(part) < 0:
			out.append("%s: travel and delay cannot be negative" % part)
	return out
