class_name CloseUpLook
extends Resource
## How a face reads in a close-up (FaceCloseUp): brows through the fringe, and on a camera cut to a big face a
## light of its own with no cast shadow and a brightness cap. File: content/presentation/close_up_look.tres.

## The head bone the face light and the fade by view angle follow. The model faces +Z at rest.
@export var head_bone: StringName
## The height of a face in metres, for its share of the picture.
@export var face_metres: float

@export_group("When")
## A face at least this tall (share of the picture's height) is a close-up.
@export_range(0.01, 2.0) var face_share: float  # tune-ok
## The camera made a cut when in one frame it moved more than this, turned more than this, or its lens
## changed more than this. The close-up light is switched only then.
@export var cut_metres: float
@export var cut_degrees: float
@export var cut_fov_degrees: float

@export_group("Face light")
## Degrees round from straight ahead of the face, toward the side the camera is on, and up.
@export_range(0.0, 180.0) var light_yaw_degrees: float  # tune-ok
@export_range(-60.0, 60.0) var light_pitch_degrees: float  # tune-ok
## The face takes its level and colour from the stage's key light, so it matches the neck: this many times
## the key, never under `light_floor` or over `light_max` (1 = the painted colour).
@export var light_energy: float
@export var light_floor: float
@export var light_max: float
## How much of the key light's colour the face takes (0 = white light).
@export_range(0.0, 1.0) var light_tint: float
## The most light face skin can take, lamps of effects included.
@export var light_cap: float

@export_group("Brows through the fringe")
## How much of the brow is seen through the hair (0 = the trick is off).
@export_range(0.0, 1.0) var through_strength: float
## How far (metres) behind the hair a brow may sit and still show. A hand farther in front hides it.
@export var through_reach: float
## The brow is gone when the camera is this far to the side, or above or below.
@export_range(1.0, 90.0) var through_gone_yaw_degrees: float  # tune-ok
@export_range(1.0, 90.0) var through_gone_pitch_degrees: float  # tune-ok
## Light on the shown-through pixels where the arena lights them.
@export var through_shade: float

@export var faces: Array[CloseUpFace] = []


func face_for(skin_id: StringName) -> CloseUpFace:
	for f in faces:
		if f != null and f.skin_id == skin_id:
			return f
	return null


## The entry for the first of `skin_ids` that has one, like FaceExpressions.set_for_any().
func face_for_any(skin_ids: Array[StringName]) -> CloseUpFace:
	for skin_id in skin_ids:
		var out := face_for(skin_id)
		if out != null:
			return out
	return null


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if head_bone.is_empty() or face_metres <= 0.0 or face_share <= 0.0:
		out.append("close-up: head_bone, face_metres and face_share must be set")
	if cut_metres <= 0.0 or cut_degrees <= 0.0 or cut_fov_degrees <= 0.0:
		out.append("close-up: cut_metres, cut_degrees and cut_fov_degrees must be above 0")
	if light_energy <= 0.0 or light_floor <= 0.0 or light_max < light_floor or light_cap < light_max:
		out.append("close-up: need light_energy > 0 and 0 < light_floor <= light_max <= light_cap")
	if light_tint < 0.0 or light_tint > 1.0:
		out.append("close-up: light_tint must be 0 to 1")
	if through_strength < 0.0 or through_strength > 1.0 or through_reach < 0.0 or through_shade < 0.0:
		out.append("close-up: through_strength must be 0 to 1, through_reach and through_shade not negative")
	if through_gone_yaw_degrees <= 0.0 or through_gone_pitch_degrees <= 0.0:
		out.append("close-up: the through_gone angles must be above 0")
	for f in faces:
		if f == null:
			out.append("close-up: an empty face entry")
		else:
			out.append_array(f.validate())
	return out
