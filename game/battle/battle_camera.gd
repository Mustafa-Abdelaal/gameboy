class_name BattleCamera
extends RefCounted
## Pure maths for the HSR-style battle camera and for who is on screen. No nodes, so it
## runs in a headless test. All numbers come from a CameraShot
## (content/presentation/camera/); CameraDirector moves the camera.


## Where the camera stands and what it looks at. `anchor` is the unit the camera stands
## behind (feet position), `toward` is what it looks down the line at (the enemy group, or
## the attacking enemy). `focus` pushes the view toward a point (a target being picked or hit);
## pass has_focus = false for none. The numbers are the shot's. Returns [camera_position, look_at_point].
static func frame(anchor: Vector3, toward: Vector3, focus: Vector3, has_focus: bool, shot: CameraShot) -> Array[Vector3]:
	var pos := camera_position(anchor, toward, shot.back, shot.side, shot.height)
	var look := anchor.lerp(toward, shot.look_share) + Vector3.UP * shot.look_height
	if has_focus:
		look = look.lerp(focus + Vector3.UP * shot.look_height, shot.focus_share)
		pos += (look - pos).normalized() * shot.push
	return [pos, look]


## Where a camera stands: `back` metres behind `anchor` (away from `toward`), `side` to the right
## of that line (negative `back` = in front of the anchor) and `height` up. Used by shots and move keys.
static func camera_position(anchor: Vector3, toward: Vector3, back: float, side: float, height: float) -> Vector3:
	var dir := toward - anchor
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.001 else Vector3.RIGHT  # tune-ok
	var right := dir.cross(Vector3.UP).normalized()
	return anchor - dir * back + Vector3.UP * height + right * side


## The camera's transform for a position, a look-at point and a roll (degrees, positive = the
## picture turns clockwise on screen).
static func transform_for(pos: Vector3, look: Vector3, roll_degrees: float) -> Transform3D:
	var b := Basis.looking_at(look - pos, Vector3.UP)
	if roll_degrees != 0.0:
		b = b.rotated(b.z, deg_to_rad(-roll_degrees))
	return Transform3D(b, pos)


## Average of some positions (the enemy group, the living front row). Zero when empty.
static func centroid(points: Array[Vector3]) -> Vector3:
	if points.is_empty():
		return Vector3.ZERO
	var sum := Vector3.ZERO
	for p in points:
		sum += p
	return sum / points.size()


## Whether a party hero's model is on screen. With only_actor off everyone shows (the old view).
## With it on: back-row heroes never show; a front-row hero shows while it is the actor or is
## revealed (it is hit, healed or buffed by the action that is playing).
static func party_visible(only_actor: bool, in_back_row: bool, is_actor: bool, revealed: bool) -> bool:
	if not only_actor:
		return true
	if in_back_row:
		return false
	return is_actor or revealed
