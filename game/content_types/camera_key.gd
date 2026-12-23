class_name CameraKey
extends Resource
## One key of a CameraMove (a short camera path played by a `camera_move` cue). Positions are in
## "anchor space", the same meaning as a CameraShot: the camera stands `back` metres behind the
## anchor (measured away from the look_at point; negative = in front of the anchor), `side` to the
## right of that line and `height` up. Resolved from the live unit positions when the move starts.

## Who or what a key is measured from or looks at.
enum Anchor { ACTOR, TARGET, TARGETS_CENTRE, ENEMIES_CENTRE, PARTY_CENTRE }
## How the camera travels from the previous key to this one: a straight line, or a turn around
## this key's anchor (it never cuts through the subject).
enum Path { LINE, ORBIT }

## Frames (at the move's `fps`) after the cue fired. Two keys on one frame are a cut.
@export var frame: int
@export var anchor: Anchor
@export var look_at: Anchor
@export var back: float
@export var side: float
@export var height: float
@export var look_height: float
## 0 = look at the anchor, 1 = look at the look_at point.
@export var look_share: float
## Metres (scaled like `back`) the look point stands further toward the look_at point. Unlike look_share it does
## not change with the distance between the fighters, so a close view of the hero is framed alike in every slot.
@export var look_ahead := 0.0
## Camera tilt in degrees (positive = clockwise on screen).
@export var roll_degrees: float
@export var fov: float
@export var path: Path
## How the leg from the previous key to this one is eased.
@export var ease: CameraShot.Ease
## On: the leg into this key turns the view at an even pace. Off: the look point slides in a straight line,
## which spins the picture whenever that line passes close to the camera.
@export var even_turn := false
## Whose height scales back, side, height and look_height (CameraRig.size_scale).
@export var size_from: CameraShot.SizeFrom = CameraShot.SizeFrom.NONE
## On: an ACTOR or TARGET anchor or look_at is that unit's head bone instead of its feet, followed
## every frame, so height and look_height are offsets from the head (a face close-up).
@export var from_head := false


## The camera pose this key gives for live positions. `facing` is the direction the actor faces
## (toward the other side); it only matters when the anchor and look_at points are the same.
func pose_for(anchor_point: Vector3, look_point: Vector3, facing: Vector3, size := 1.0) -> CameraPose:
	var toward := look_point
	var flat := look_point - anchor_point
	flat.y = 0.0
	if flat.length() <= 0.001:  # tune-ok
		toward = anchor_point + facing
	var pos := BattleCamera.camera_position(anchor_point, toward, back * size, side * size, height * size)
	var ahead := toward - anchor_point
	ahead.y = 0.0
	var look := anchor_point.lerp(look_point, look_share) + ahead.normalized() * look_ahead * size + Vector3.UP * look_height * size
	return CameraPose.make(pos, look, roll_degrees, fov)


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if frame < 0:
		out.append("camera key: frame must not be negative")
	if fov < 10.0 or fov > 90.0:  # tune-ok
		out.append("camera key: fov must be between 10 and 90")
	if look_share < 0.0 or look_share > 1.0:
		out.append("camera key: look_share must be between 0 and 1")
	if absf(roll_degrees) > 45.0:  # tune-ok
		out.append("camera key: roll_degrees beyond 45 is not a camera tilt")
	return out
