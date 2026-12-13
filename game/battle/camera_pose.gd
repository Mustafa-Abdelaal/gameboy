class_name CameraPose
extends RefCounted
## A camera placement: where it stands, what it looks at, its roll (degrees) and field of view.
## Pure data plus a blend, so the layering maths runs in a headless test.

var position := Vector3.ZERO
var look := Vector3.FORWARD
var roll := 0.0
var fov := 40.0  # tune-ok


static func make(pos: Vector3, look_at: Vector3, roll_degrees: float, field_of_view: float) -> CameraPose:
	var p := CameraPose.new()
	p.position = pos
	p.look = look_at
	p.roll = roll_degrees
	p.fov = field_of_view
	return p


func copy() -> CameraPose:
	return CameraPose.make(position, look, roll, fov)


## `t` = 0 gives `a`, 1 gives `b`.
static func mix(a: CameraPose, b: CameraPose, t: float) -> CameraPose:
	return CameraPose.make(a.position.lerp(b.position, t), a.look.lerp(b.look, t), lerpf(a.roll, b.roll, t), lerpf(a.fov, b.fov, t))
