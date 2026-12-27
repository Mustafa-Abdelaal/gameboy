class_name WeaponSteer
extends SkeletonModifier3D
## Steers the big weapon in a fighter's hand (WeaponHolds.hand, the right one unless said) by itself during a move (a `steer` cue): its place in front of the
## body and the way its face looks come from named holds (WeaponHolds), blended one into the next (SteerPath). That arm is
## bent so that the fist stays on the grip (or left to the clip: WeaponHold.in_fist), and the other hand lies on the weapon where a hold asks for it. The weapon
## never sinks into the floor. The body stays with the clip. Runs on the fighter's own clock, before the cloth springs.
## All maths is in the skeleton's own space, with the body axes of its rest pose.

const LOOK_AGAIN := 3  # the hand turns on the grip, that moves the wrist a little, that turns the hand...  # tune-ok
const TINY := 0.00001  # tune-ok

## One arm of this skeleton: its bones and what its rest pose says about them.
class Arm:
	var upper := -1
	var lower := -1
	var hand := -1
	var upper_length := 0.0
	var lower_length := 0.0
	var upper_at_rest: Basis  # the upper arm's turn, seen from the frame of its own direction and the elbow's hinge
	var lower_at_rest: Basis
	var hand_on_lower: Basis  # the hand against the forearm
	var fingers: Vector3  # the hand bone's own direction along the fingers
	var palm: Vector3  # and out of the palm
	var elbow: Vector3  # where the elbow points when the arm reaches ahead

## Where the weapon is: the middle of its grip and its turn.
class Spot:
	var grip: Vector3
	var turn: Quaternion
	var slide := 0.0  # metres the fist is away from the grip, toward the long end (WeaponHold.in_fist)

var _holds: WeaponHolds
var _weapon: Node3D
var _hangs := Transform3D.IDENTITY  # the weapon in the hand bone, as the skin has it
var _path: SteerPath
var _fps := 1.0
var _t := 0.0
var _leaving := 0.0  # seconds a broken off path still takes to go, 0 = it is played
var _left_for := 0.0
var _floor_y := 0.0  # the floor, world metres

var _arms: Array[Arm] = []  # the weapon's arm, the other one
var _mirror := 1.0  # -1 when the weapon is in the left hand
var _right := Vector3.RIGHT  # the body's own directions at rest
var _ahead := Vector3.BACK
var _weapon_axes := Basis.IDENTITY  # x = to the holder's left when the long end is down, y = the face, z = the long end, on the weapon
var _corners := PackedVector3Array()  # the points of the weapon that can touch the floor first


## Takes the weapon that hangs on the hand bone `hand` of the skeleton this helper sits under. False when the skeleton has no arms.
func take(holds: WeaponHolds, weapon: Node3D, hand: int) -> bool:
	var sk := get_skeleton()
	_holds = holds
	_weapon = weapon
	_hangs = weapon.transform
	var left := holds.hand == WeaponHolds.Hand.LEFT
	_mirror = -1.0 if left else 1.0
	_arms = [_arm(sk, "Left" if left else "Right", hand), _arm(sk, "Right" if left else "Left", -1)]
	if _arms[0] == null or _arms[1] == null:
		return false
	var across := sk.get_bone_global_rest(_arms[0].upper).origin - sk.get_bone_global_rest(_arms[1].upper).origin
	_right = Vector3(across.x, 0.0, across.z).normalized() * _mirror
	_ahead = Vector3.UP.cross(_right)
	for i in _arms.size():
		_learn(sk, _arms[i], _mirror if i == 0 else -_mirror)
	var face := holds.face.normalized()
	var down := holds.long_end.normalized()
	_weapon_axes = Basis(face.cross(down), face, down)
	_corners = _outermost(weapon)
	return true


## Plays the points of a cue, `fps` frames a second. `floor_y`: the height of the floor in the world.
func steer(path: SteerPath, fps: float, floor_y: float) -> void:
	_path = path
	_fps = fps
	_floor_y = floor_y
	_t = 0.0
	_leaving = 0.0


func is_steering() -> bool:
	return _path != null


## The move is over: a weapon that is still steered goes back into the hand.
func leave() -> void:
	if _path != null and _leaving <= 0.0:
		_leaving = _holds.leave_seconds
		_left_for = 0.0


## Back in the hand at once (a teleport, a restart).
func reset() -> void:
	_path = null
	_leaving = 0.0
	if is_instance_valid(_weapon):
		_weapon.transform = _hangs


func _process_modification_with_delta(delta: float) -> void:
	if _path == null:
		return
	if _leaving > 0.0:
		_left_for += delta  # the path itself stands still
	else:
		_t += delta
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(_weapon) or _t * _fps >= _path.last_frame() or (_leaving > 0.0 and _left_for >= _leaving):
		reset()
		return
	_pose(sk)


func _pose(sk: Skeleton3D) -> void:
	var on_way := _path.at(_t * _fps)
	var k: float = on_way[2]  # tune-ok
	var here := _hold_of(on_way[0])
	var there := _hold_of(on_way[1])
	var hand := sk.get_bone_global_pose(_arms[0].hand)
	var size := hand.basis.get_scale()
	hand = hand.orthonormalized()
	var hanging := Spot.new()
	hanging.grip = hand * (_hangs * _holds.grip)
	hanging.turn = (hand.basis * _hangs.basis).get_rotation_quaternion()
	var steered := lerpf(1.0 if here != null else 0.0, 1.0 if there != null else 0.0, k)  # 0 = as the clip has it
	var bent := lerpf(_bends_arm(here), _bends_arm(there), k)  # how much of the arm is ours: a weapon that turns in the fist leaves it alone
	var left := lerpf(1.0 if here != null and here.left_hand else 0.0, 1.0 if there != null and there.left_hand else 0.0, k)
	var stands := lerpf(1.0 if here != null and here.stands else 0.0, 1.0 if there != null and there.stands else 0.0, k)
	var flow := _path.flow_at(_t * _fps)
	var at := _between(_spot(sk, here, hanging), _spot(sk, there, hanging), k) if flow.is_empty() else _flowing(sk, here, there, flow, k, hanging)
	if _leaving > 0.0:
		var stay := 1.0 - smoothstep(0.0, _leaving, _left_for)
		at = _between(hanging, at, stay)
		steered *= stay
		bent *= stay
		left *= stay
	if steered <= 0.0:
		_weapon.transform = _hangs
		return
	at.grip -= at.turn * _holds.long_end.normalized() * at.slide / _size(sk)
	if bent > 0.0:
		at.grip.y += maxf(_floor(sk) - _lowest(sk, at), 0.0) * bent
		var loose := lerpf(1.0 if here != null and here.let_go else 0.0, 1.0 if there != null and there.let_go else 0.0, k) * bent
		if loose < 1.0:
			_hold_loosely(sk, at, bent, stands, loose)
	var pose := Transform3D(Basis(at.turn), Vector3.ZERO)
	pose.origin = at.grip - pose.basis * _holds.grip
	var drawn := sk.get_bone_global_pose(_arms[0].hand)
	pose.basis = pose.basis.scaled_local(size * _hangs.basis.get_scale())
	_weapon.transform = drawn.affine_inverse() * pose
	if left > 0.0:
		var from := here if here != null and here.left_hand else there
		var to := there if there != null and there.left_hand else here
		_lay_left(sk, pose.orthonormalized(), from.left_at.lerp(to.left_at, k), left)


func _hold_of(hold_name: StringName) -> WeaponHold:
	return _holds.holds.get(hold_name) as WeaponHold


func _bends_arm(hold: WeaponHold) -> float:
	return 1.0 if hold != null and not hold.in_fist else 0.0


## Where a hold puts the weapon now; no hold = where it hangs.
func _spot(sk: Skeleton3D, hold: WeaponHold, hanging: Spot) -> Spot:
	if hold == null:
		return hanging
	var out := Spot.new()
	var flat := Basis(Vector3.UP, -deg_to_rad(hold.yaw)) * Basis(_right, _ahead, Vector3.UP)  # x right, y ahead, z up of the way it looks
	var tipped := flat * Basis(Vector3.RIGHT, deg_to_rad(hold.tilt)) * Basis(Vector3.DOWN, deg_to_rad(hold.roll))
	var seen := Basis(tipped.y.cross(-tipped.z), tipped.y, -tipped.z)
	out.turn = (seen * _weapon_axes.transposed()).get_rotation_quaternion()
	if hold.in_fist:
		out.grip = hanging.grip
		out.slide = hold.slide
		return out
	var metre := 1.0 / _size(sk)
	var from := Vector3.ZERO if hold.stands else _chest(sk)
	out.grip = from + (_right * hold.place.x + Vector3.UP * hold.place.y + _ahead * hold.place.z) * metre
	if hold.stands:
		out.grip.y += _floor(sk) - _lowest(sk, out)
	return out


static func _between(a: Spot, b: Spot, k: float) -> Spot:
	var out := Spot.new()
	out.grip = a.grip.lerp(b.grip, k)
	out.turn = a.turn.slerp(b.turn, k)
	out.slide = lerpf(a.slide, b.slide, k)
	return out


## Like `_between` on a flow line of the path (`flow` from SteerPath.flow_at): the speed at both ends fits the lines around it.
func _flowing(sk: Skeleton3D, here: WeaponHold, there: WeaponHold, flow: Array, k: float, hanging: Spot) -> Spot:
	var a := _spot(sk, here, hanging)
	var b := _spot(sk, there, hanging)
	var time := float(flow[4] - flow[3])  # tune-ok
	var grip := (b.grip - a.grip) / time
	var turn := FlowCurve.way(a.turn, b.turn) / time
	var slide := (b.slide - a.slide) / time
	var leaving := Spot.new()  # as speeds, the turn in turn_speeds
	var arriving := Spot.new()
	var turn_speeds: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	if flow[0] != &"":
		var p := _spot(sk, _hold_of(flow[0]), hanging)
		var before := float(flow[3] - flow[2])  # tune-ok
		leaving.grip = FlowCurve.speed3((a.grip - p.grip) / before, grip, before, time)
		turn_speeds[0] = FlowCurve.speed3(FlowCurve.way(p.turn, a.turn) / before, turn, before, time)
		leaving.slide = FlowCurve.speed((a.slide - p.slide) / before, slide, before, time)
	if flow[1] != &"":
		var n := _spot(sk, _hold_of(flow[1]), hanging)
		var after := float(flow[5] - flow[4])  # tune-ok
		arriving.grip = FlowCurve.speed3(grip, (n.grip - b.grip) / after, time, after)
		turn_speeds[1] = FlowCurve.speed3(turn, FlowCurve.way(b.turn, n.turn) / after, time, after)
		arriving.slide = FlowCurve.speed(slide, (n.slide - b.slide) / after, time, after)
	var out := Spot.new()
	out.grip = FlowCurve.between3(a.grip, b.grip, leaving.grip, arriving.grip, time, k)
	out.turn = FlowCurve.between_turns(a.turn, b.turn, turn_speeds[0], turn_speeds[1], time, k)
	out.slide = FlowCurve.between(a.slide, b.slide, leaving.slide, arriving.slide, time, k)
	return out


## The middle between the shoulders.
func _chest(sk: Skeleton3D) -> Vector3:
	return sk.get_bone_global_pose(_arms[0].upper).origin.lerp(sk.get_bone_global_pose(_arms[1].upper).origin, 0.5)  # tune-ok


func _size(sk: Skeleton3D) -> float:
	return maxf(sk.global_transform.basis.get_scale().y, TINY)


func _floor(sk: Skeleton3D) -> float:
	return (_floor_y - sk.global_position.y) / _size(sk)


## The height of the weapon's lowest point.
func _lowest(_sk: Skeleton3D, at: Spot) -> float:
	var up := at.turn.inverse() * Vector3.UP
	var low := INF
	for corner in _corners:
		low = minf(low, up.dot(corner - _holds.grip))
	return at.grip.y + low


# --- The arms --------------------------------------------------------------------

## The weapon's arm goes to the grip, and back to the clip's own arm as far as it lets go (`loose`, 0 to 1).
## The weapon stays where the hold asks, also when that is further away than the arm reaches.
func _hold_loosely(sk: Skeleton3D, at: Spot, weight: float, stands: float, loose: float) -> void:
	var bones: Array[int] = [_arms[0].upper, _arms[0].lower, _arms[0].hand]
	var clip := bones.map(func(bone: int) -> Quaternion: return sk.get_bone_pose_rotation(bone))
	var asked := at.grip
	_hold_grip(sk, at, weight, stands)
	at.grip = at.grip.lerp(asked, loose)
	if loose > 0.0:
		for i in bones.size():
			sk.set_bone_pose_rotation(bones[i], sk.get_bone_pose_rotation(bones[i]).slerp(clip[i], loose))


## Bends the weapon's arm so that the fist is on the grip. A grip out of reach comes nearer, and the weapon with it; one
## that `stands` (0 to 1) on the floor slides over the floor instead of being lifted.
func _hold_grip(sk: Skeleton3D, at: Spot, weight: float, stands: float) -> void:
	var arm := _arms[0]
	var shoulder := sk.get_bone_global_pose(arm.upper).origin
	var in_hand := _hangs.basis.orthonormalized()
	var along := _holds.grip_along.normalized()
	var fingers := in_hand.transposed() * arm.fingers  # on the weapon
	var wrist_off := in_hand.transposed() * (_hangs * _holds.grip)  # from the wrist to the grip, on the weapon
	var slide := 0.0  # radians the fist is turned round the bar
	var elbow := _elbow_way(sk, arm, at.grip - shoulder, weight)
	for i in LOOK_AGAIN:
		var wrist := at.grip - at.turn * (Quaternion(along, slide) * wrist_off)
		var forearm := at.turn.inverse() * (wrist - _elbow_at(arm, shoulder, wrist, elbow)).normalized()
		slide = _turn_about(along, fingers, forearm) * weight
	var turn := Basis(at.turn) * Basis(along, slide) * in_hand.transposed()
	var to_wrist := at.grip - at.turn * (Quaternion(along, slide) * wrist_off) - shoulder
	var most := _longest(arm, weight)
	if to_wrist.length() > most:
		var near := to_wrist.limit_length(most)
		if absf(to_wrist.y) < most:
			var level := Vector3(to_wrist.x, 0.0, to_wrist.z).limit_length(sqrt(most * most - to_wrist.y * to_wrist.y))
			near = near.lerp(level + Vector3.UP * to_wrist.y, stands)
		at.grip += near - to_wrist
		to_wrist = near
	_bend(sk, arm, shoulder + to_wrist, turn, elbow, weight)


## Lays the other hand's palm on the inside of the weapon at `spot` (WeaponHold.left_at).
func _lay_left(sk: Skeleton3D, weapon: Transform3D, spot: Vector2, weight: float) -> void:
	var arm := _arms[1]
	var shoulder := sk.get_bone_global_pose(arm.upper).origin
	var was := sk.get_bone_global_pose(arm.hand).orthonormalized()
	var metre := 1.0 / _size(sk)
	var face := (weapon.basis * _weapon_axes.y).normalized()
	var touch := weapon * (_holds.grip + (-_weapon_axes.x * spot.x * _mirror - _weapon_axes.z * spot.y) * metre)
	var way := touch - shoulder
	var along := (way - face * way.dot(face)).normalized() if way.cross(face).length() > TINY else weapon.basis * _weapon_axes.x * _mirror
	var from_hand := Basis(arm.fingers, arm.palm, arm.fingers.cross(arm.palm))
	var turn := Basis(along, face, along.cross(face)) * from_hand.transposed()
	var wrist := touch - (along * _holds.palm.x + face * _holds.palm.y) * metre
	wrist = was.origin.lerp(wrist, weight)
	var blended := Basis(was.basis.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), weight))
	way = wrist - shoulder
	wrist = shoulder + way.limit_length(_longest(arm, weight))
	_bend(sk, arm, wrist, blended, _elbow_way(sk, arm, way, weight), weight)


## How far from the shoulder a wrist may be: the whole arm for the clip, the holds' share of it for us.
func _longest(arm: Arm, weight: float) -> float:
	return (arm.upper_length + arm.lower_length) * lerpf(1.0, _holds.reach, weight)


## Puts the wrist on `wrist` with the hand turned as `hand`, the elbow on the side `elbow`. `weight`: how much of the arm's
## twist is ours and not the clip's.
func _bend(sk: Skeleton3D, arm: Arm, wrist: Vector3, hand: Basis, elbow: Vector3, weight: float) -> void:
	var upper := sk.get_bone_global_pose(arm.upper)
	var lower := sk.get_bone_global_pose(arm.lower)
	var was := sk.get_bone_global_pose(arm.hand)
	var middle := _elbow_at(arm, upper.origin, wrist, elbow)
	var to_elbow := (middle - upper.origin).normalized()
	var to_wrist := (wrist - middle).normalized()
	var hinge := elbow.cross((wrist - upper.origin).normalized()).normalized()
	var upper_turn := _laid(upper, lower.origin, to_elbow, _frame(to_elbow, hinge) * arm.upper_at_rest, 0.0, weight)
	var lower_ours := _frame(to_wrist, hinge) * arm.lower_at_rest
	var straight := lower_ours * arm.hand_on_lower
	var twist := _turn_about(to_wrist, straight * arm.palm, hand * arm.palm)
	var lower_turn := _laid(lower, was.origin, to_wrist, lower_ours, twist * _holds.forearm_share, weight)
	straight = Basis(to_wrist, twist) * straight
	var bend := straight.get_rotation_quaternion().angle_to(hand.get_rotation_quaternion())
	var most := deg_to_rad(_holds.wrist_bend_max)
	if bend > most:
		hand = Basis(hand.get_rotation_quaternion().slerp(straight.get_rotation_quaternion(), (1.0 - most / bend) * weight))
	sk.set_bone_global_pose(arm.upper, Transform3D(upper_turn.scaled_local(upper.basis.get_scale()), upper.origin))
	sk.set_bone_global_pose(arm.lower, Transform3D(lower_turn.scaled_local(lower.basis.get_scale()), middle))
	sk.set_bone_global_pose(arm.hand, Transform3D(hand.scaled_local(was.basis.get_scale()), wrist))


## A bone of the clip laid along `way` (its far end was at `end`), then twisted round it toward `ours`, by `more` extra radians.
static func _laid(bone: Transform3D, end: Vector3, way: Vector3, ours: Basis, more: float, weight: float) -> Basis:
	var turned := Basis(_shortest((end - bone.origin).normalized(), way)) * bone.basis.orthonormalized()
	var off := (ours * turned.transposed()).get_rotation_quaternion()
	var twist := 2.0 * atan2(Vector3(off.x, off.y, off.z).dot(way), off.w)  # tune-ok
	return Basis(way, wrapf(twist + more, -PI, PI) * weight) * turned


## The side the elbow is on when the hand goes `way` from the shoulder: ours, or the clip's as far as the weapon is free.
func _elbow_way(sk: Skeleton3D, arm: Arm, way: Vector3, weight: float) -> Vector3:
	var line := way.normalized()
	var ours := _square(_shortest(_ahead, line) * arm.elbow, line)
	var shoulder := sk.get_bone_global_pose(arm.upper).origin
	var clip_line := (sk.get_bone_global_pose(arm.hand).origin - shoulder).normalized()
	var clip := sk.get_bone_global_pose(arm.lower).origin - shoulder
	clip = _shortest(clip_line, line) * (clip - clip_line * clip.dot(clip_line))
	if clip.length() < TINY or weight >= 1.0:
		return ours
	return Quaternion(line, _turn_about(line, clip, ours) * weight) * clip.normalized()


static func _elbow_at(arm: Arm, shoulder: Vector3, wrist: Vector3, elbow: Vector3) -> Vector3:
	var way := wrist - shoulder
	var far := clampf(way.length(), absf(arm.upper_length - arm.lower_length) + TINY, arm.upper_length + arm.lower_length - TINY)
	var line := way.normalized()
	var along := (far * far + arm.upper_length * arm.upper_length - arm.lower_length * arm.lower_length) / (2.0 * far)  # tune-ok
	return shoulder + line * along + _square(elbow, line) * sqrt(maxf(arm.upper_length * arm.upper_length - along * along, 0.0))


static func _arm(sk: Skeleton3D, side: String, hand: int) -> Arm:
	var arm := Arm.new()
	arm.upper = sk.find_bone(side + "UpperArm")
	arm.lower = sk.find_bone(side + "LowerArm")
	arm.hand = hand if hand >= 0 else sk.find_bone(side + "Hand")
	return arm if mini(mini(arm.upper, arm.lower), arm.hand) >= 0 else null


func _learn(sk: Skeleton3D, arm: Arm, side: float) -> void:
	var upper := sk.get_bone_global_rest(arm.upper)
	var lower := sk.get_bone_global_rest(arm.lower)
	var hand := sk.get_bone_global_rest(arm.hand)
	var to_elbow := (lower.origin - upper.origin).normalized()
	var to_wrist := (hand.origin - lower.origin).normalized()
	var hinge := to_elbow.cross(_ahead).normalized()  # at rest the elbow bends to the front
	arm.upper_length = upper.origin.distance_to(lower.origin)
	arm.lower_length = lower.origin.distance_to(hand.origin)
	arm.upper_at_rest = _frame(to_elbow, hinge).transposed() * upper.basis.orthonormalized()
	arm.lower_at_rest = _frame(to_wrist, hinge).transposed() * lower.basis.orthonormalized()
	arm.hand_on_lower = lower.basis.orthonormalized().transposed() * hand.basis.orthonormalized()
	var flat := hand.basis.orthonormalized().transposed()
	arm.fingers = flat * to_wrist
	arm.palm = flat * _square(Vector3.DOWN, to_wrist)  # at rest the arms are out to the sides, palms down
	arm.elbow = _right * _holds.elbow.x * side + Vector3.UP * _holds.elbow.y + _ahead * _holds.elbow.z


## The points of a weapon that stick out furthest, on the weapon.
static func _outermost(weapon: Node3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	for node: Node in weapon.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var at := mesh.transform
		var parent := mesh.get_parent()
		while parent != weapon:
			if parent is Node3D:
				at = (parent as Node3D).transform * at
			parent = parent.get_parent()
		if mesh.mesh != null:
			var hull := mesh.mesh.create_convex_shape(true, false)
			if hull != null:
				points.append_array(at * hull.points)
	return points


# --- Small maths ------------------------------------------------------------------

## The part of `v` square to `line`, one long.
static func _square(v: Vector3, line: Vector3) -> Vector3:
	var out := v - line * v.dot(line)
	return out.normalized() if out.length() > TINY else line.cross(Vector3.RIGHT if absf(line.x) < 0.7 else Vector3.UP).normalized()  # tune-ok


static func _frame(way: Vector3, hinge: Vector3) -> Basis:
	var side := _square(hinge, way)
	return Basis(way, side, way.cross(side))


static func _shortest(from: Vector3, to: Vector3) -> Quaternion:
	var across := from.cross(to)
	if across.length() < TINY:
		return Quaternion.IDENTITY if from.dot(to) > 0.0 else Quaternion(_square(Vector3.UP, from), PI)
	return Quaternion(across.normalized(), from.angle_to(to))


## Radians to turn round `axis` so that `from` comes to lie over `to`.
static func _turn_about(axis: Vector3, from: Vector3, to: Vector3) -> float:
	var a := from - axis * from.dot(axis)
	var b := to - axis * to.dot(axis)
	return a.signed_angle_to(b, axis) if a.length() > TINY and b.length() > TINY else 0.0
