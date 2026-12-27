class_name FlowCurve
extends RefCounted
## One smooth curve through a row of points at uneven moments: it passes each point without stopping and never swings
## out beyond a point. Used by a camera move that `flows` (CameraMove) and by `flow` lines of a weapon's path (SteerPath).
## A turn is worked on as an axis times an angle in radians, so that it can be handled like a direction.

const THIRD := 1.0 / 3.0  # tune-ok


## The speed at a point, from the speeds `before` and `after` it and how long those two stretches last. Zero where the
## way turns round; else nearer the slower of the two, which is what keeps the curve from swinging out.
static func speed(before: float, after: float, time_before: float, time_after: float) -> float:
	if before * after <= 0.0:
		return 0.0
	var a := 2.0 * time_after + time_before  # tune-ok
	var b := time_after + 2.0 * time_before  # tune-ok
	return (a + b) / (a / before + b / after)


static func speed3(before: Vector3, after: Vector3, time_before: float, time_after: float) -> Vector3:
	return Vector3(speed(before.x, after.x, time_before, time_after), speed(before.y, after.y, time_before, time_after), speed(before.z, after.z, time_before, time_after))


## From a to b in `time` seconds (or frames), leaving at speed `leaving` and arriving at speed `arriving`; `k` 0 to 1.
static func between(a: float, b: float, leaving: float, arriving: float, time: float, k: float) -> float:
	return bezier_interpolate(a, a + leaving * time * THIRD, b - arriving * time * THIRD, b, k)


static func between3(a: Vector3, b: Vector3, leaving: Vector3, arriving: Vector3, time: float, k: float) -> Vector3:
	return a.bezier_interpolate(a + leaving * time * THIRD, b - arriving * time * THIRD, b, k)


## The same for a turn; the speeds are axis times radians, seen from the turning thing itself.
static func between_turns(a: Quaternion, b: Quaternion, leaving: Vector3, arriving: Vector3, time: float, k: float) -> Quaternion:
	var out := a * turn_of(leaving * time * THIRD)
	var into := b * turn_of(-arriving * time * THIRD)
	var middle := out.slerp(into, k)
	return a.slerp(out, k).slerp(middle, k).slerp(middle.slerp(into.slerp(b, k), k), k)


## The way from one turn to the other (the short way round), as axis times radians.
static func way(from: Quaternion, to: Quaternion) -> Vector3:
	var q := (from.inverse() * to).normalized()
	if q.w < 0.0:
		q = -q
	var axis := Vector3(q.x, q.y, q.z)
	var sine := axis.length()
	return axis * 2.0 if sine < 0.000001 else axis * (2.0 * atan2(sine, q.w) / sine)  # tune-ok


static func turn_of(way_: Vector3) -> Quaternion:
	var angle := way_.length()
	return Quaternion.IDENTITY if angle < 0.000001 else Quaternion(way_ / angle, angle)  # tune-ok
