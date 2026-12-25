class_name FaceGaze
extends Resource
## One character's eyes: which bones turn them, how far, and the small life in a held face. Part of a
## FaceSet (content/presentation/face_expressions.tres); EyeGaze plays it. Degrees; frames at 60 a second.
## Look only: nothing here touches gameplay.

## The eye bones, her own left eye first. A model without them keeps its eyes as the clips have them.
@export var eye_bones: Array[StringName] = []
## The iris bones, scaled by FaceSet.iris_sizes. Empty: this face has no iris to resize.
@export var iris_bones: Array[StringName] = []
@export var head_bone: StringName
## True: the eyes move only for a `face` cue that names a look.
@export var cue_only: bool

@export_group("Limits")
@export var inward_degrees: float  # toward the nose
@export var outward_degrees: float  # toward the ear
@export var up_degrees: float
@export var down_degrees: float
@export var iris_smallest: float = 1.0  # tune-ok
@export var iris_largest: float = 1.0  # tune-ok
## Where the look `away` puts the eyes: x to her left, y up.
@export var away_degrees: Vector2

@export_group("Lids")
## Lid shape -> (added per degree looking down, added per degree looking up, the most the follow may
## raise it to; 0 = no limit). Laid on top of what the expression gives.
@export var lid_follow: Dictionary[StringName, Vector3] = {}
## Frames the lid follow takes to come and go when the eyes shut.
@export var lid_follow_frames: float

@export_group("Moves")
## A move shorter than `big_degrees` takes `small_frames`; a longer one `big_frames_min` to
## `big_frames_max`, the longest from `biggest_degrees` on.
@export var small_frames: float
@export var big_degrees: float
@export var big_frames_min: float
@export var big_frames_max: float
@export var biggest_degrees: float
## A move this far or farther starts with a blink, when one is allowed.
@export var blink_from_degrees: float
## The wanted direction moving this far within one frame (a camera cut) is a new move, not following.
@export var jump_degrees: float

@export_group("Glance")
@export var glance_degrees: float
## A face must be held this long before the first glance.
@export var glance_after_frames: float
@export var glance_min_frames: float  # how long the eyes stay away
@export var glance_max_frames: float
@export var glance_wait_min_frames: float  # from one glance to the next
@export var glance_wait_max_frames: float
## Glances only while the face is at least this share of the picture's height.
@export var glance_face_share: float
## How tall the face is in metres, to work that share out.
@export var face_metres: float


## Frames a move of `degrees` takes.
func move_frames(degrees: float) -> float:
	if degrees < big_degrees:
		return small_frames
	return lerpf(big_frames_min, big_frames_max, clampf(inverse_lerp(big_degrees, biggest_degrees, degrees), 0.0, 1.0))


func validate() -> Array[String]:
	var out: Array[String] = []
	if eye_bones.size() != 2:  # tune-ok
		out.append("gaze: eye_bones needs two bones, the left one first")
	if not iris_bones.is_empty() and iris_bones.size() != 2:  # tune-ok
		out.append("gaze: iris_bones needs two bones or none")
	if head_bone == &"":
		out.append("gaze: head_bone is empty")
	for limit: float in [inward_degrees, outward_degrees, up_degrees, down_degrees]:
		if limit <= 0.0 or limit > 45.0:  # tune-ok
			out.append("gaze: every eye limit must be above 0 and at most 45 degrees")
			break
	if iris_smallest <= 0.0 or iris_smallest > 1.0 or iris_largest < 1.0:
		out.append("gaze: iris sizes need 0 < smallest <= 1 <= largest")
	if small_frames <= 0.0 or big_frames_min <= 0.0 or big_frames_max < big_frames_min or biggest_degrees <= big_degrees:
		out.append("gaze: move frames must be above 0, min <= max, biggest_degrees above big_degrees")
	if lid_follow_frames <= 0.0 or blink_from_degrees <= 0.0 or jump_degrees <= 0.0:
		out.append("gaze: lid_follow_frames, blink_from_degrees and jump_degrees must be above 0")
	if glance_degrees < 0.0 or glance_after_frames < 0.0 or glance_min_frames <= 0.0 or glance_max_frames < glance_min_frames:
		out.append("gaze: the glance needs degrees and after_frames 0 or more, 0 < min frames <= max")
	if glance_wait_min_frames < glance_max_frames or glance_wait_max_frames < glance_wait_min_frames:
		out.append("gaze: the wait between glances needs longest glance <= min <= max")
	if glance_face_share <= 0.0 or face_metres <= 0.0:
		out.append("gaze: glance_face_share and face_metres must be above 0")
	return out
