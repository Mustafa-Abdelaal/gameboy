class_name ClothPace
extends SkeletonModifier3D
## Keeps spring cloth swinging the same at 30, 60 or 144 pictures a second and in slow motion.
## Godot's SpringBoneSimulator3D brakes a joint once per picture, whatever the picture's length, so the same numbers
## swing far at 30 pictures a second and hardly at all at 144. The numbers of a SkirtPhysicsData are meant for its
## `reference_rate`; before every advance this works out the numbers that give the same swing for a step of this length.
##
## How: one joint near its rest is a damped swing. Per reference step it keeps a share `keeps` of its speed and the pull
## brings it back by the share `back`; from those two come the swing's decay and angle per step, and from these the two
## numbers for a step `n` times as long after one of `m` times (both 1 = exactly the numbers in the data).
## While the body moves, the cloth trails behind it, and that distance must not follow the picture rate either: so this
## sits right before the springs, sees how fast each joint's place moves, and adds the push that is missing (`trail`).
##
## It also moves the point the springs swing round (their centre), when the data asks for it. What the centre does
## together with the body, the cloth does not feel. Without the settings the centre is the model itself. With
## `travel_share` it stays behind a little when the hero travels, and with `top_speed` it goes along with everything
## that is faster (a leap home at the end of a clip, a teleport), so that a leap cannot throw the cloth up.

## Closer than this to zero there is nothing to divide by.
const STILL := 0.0001  # tune-ok
## Radians of a swing: a longer picture skips the swing and just settles.
const NEAR_HALF_TURN := 3.0  # tune-ok
## After a picture this many reference steps long (loading, a hitch) the cloth has settled: nothing is under way.
const LONG_PICTURE := 6.0  # tune-ok

var _sim: SpringBoneSimulator3D
var _data: SkirtPhysicsData
var _joints: Array[Dictionary] = []  # setting, joint, pull (stiffness and gravity together), stiffness, keeps, gravity, length, bone, tail, was
var _centre: Node3D  # the springs swing relative to this, or null = the world
var _centres: Array[Dictionary] = []  # node, bone (the cloth hangs from it), off (from the model to the centre), was (the bone's place)
var _centre_of: Array[int] = []  # per chain: its place in _centres
var _body_at := Vector3.ZERO  # the model's place at the last step
var _last := 0.0  # the step before this one, in reference steps; 0 = none yet


static func create(sim: SpringBoneSimulator3D, data: SkirtPhysicsData, centre: Node3D) -> ClothPace:
	var pace := ClothPace.new()
	pace.name = "ClothPace"
	pace._sim = sim
	pace._data = data
	pace._centre = centre
	for i in data.chains.size():
		sim.set_individual_config(i, true)
	if centre != null and data.moves_centre():
		pace._make_centres(sim.get_parent() as Skeleton3D)
	return pace


## One centre for all chains that hang from the same bone: the head moves another way than the hips.
func _make_centres(skeleton: Skeleton3D) -> void:
	var cloth := _cloth_bones(skeleton)
	var known: Array[int] = []
	for i in _data.chains.size():
		var from := skeleton.find_bone(_data.chains[i]["root"])
		while from >= 0 and cloth.has(from):
			from = skeleton.get_bone_parent(from)
		var place := known.find(from)
		if place < 0:
			place = known.size()
			known.append(from)
			var node := Node3D.new()
			node.name = "ClothCentre%d" % place
			node.top_level = true
			_sim.add_child(node)
			_centres.append({"node": node, "bone": from, "off": Vector3.ZERO, "was": Vector3.ZERO})
		_centre_of.append(place)
		_sim.set_center_node(i, _sim.get_path_to(_centres[place]["node"]))


func _cloth_bones(skeleton: Skeleton3D) -> Dictionary:
	var out := {}
	for c in _data.chains:
		var root := skeleton.find_bone(c["root"])
		var bone := skeleton.find_bone(c["end"])
		while bone >= 0 and bone != root:
			out[bone] = true
			bone = skeleton.get_bone_parent(bone)
		out[root] = true
	return out


## Puts every centre where the cloth should feel it for this step. Only its place: gravity and wind are read in the
## centre's own directions, so it must stay turned like the model.
func _move_centres(skeleton: Skeleton3D, step: float) -> void:
	var body := _centre.global_transform
	var into_body := body.affine_inverse()
	var travel := (body.origin - _body_at) * _data.travel_share
	_body_at = body.origin
	for c in _centres:
		var place := into_body * skeleton.global_transform
		if int(c["bone"]) >= 0:
			place *= skeleton.get_bone_global_pose(c["bone"])
		var shift := Vector3.ZERO
		if _last > 0.0:
			var felt := body.basis * (place.origin - (c["was"] as Vector3)) + travel
			shift = -travel
			if _data.top_speed > 0.0:
				shift += felt - felt.limit_length(_data.top_speed * step)
		c["was"] = place.origin
		c["off"] = (c["off"] as Vector3) + into_body.basis * shift if _last > 0.0 else Vector3.ZERO
		(c["node"] as Node3D).global_transform = body * Transform3D(Basis.IDENTITY, c["off"])


func _process_modification_with_delta(step: float) -> void:
	if step <= 0.0:
		return
	if _joints.is_empty():
		_find_joints()
	var skeleton := get_skeleton()
	var to_centre := skeleton.global_transform
	if _centre != null:
		to_centre = _centre.global_transform.affine_inverse() * to_centre
	var to_centres: Array[Transform3D] = []
	if not _centres.is_empty():
		_move_centres(skeleton, step)
		for c in _centres:
			to_centres.append((c["node"] as Node3D).global_transform.affine_inverse() * skeleton.global_transform)
	var fresh := _last <= 0.0 or _last > LONG_PICTURE
	var n := step * _data.reference_rate
	var m := n if fresh else _last
	_last = n
	var push := _sim.external_force
	for j in _joints:
		var pull: float = j["pull"]
		var length: float = j["length"]
		var now := at_step(pull, j["keeps"], length, _data.reference_rate, n, m)
		var i: int = j["setting"]
		var k: int = j["joint"]
		_sim.set_joint_stiffness(i, k, j["stiffness"] * now.x)
		_sim.set_joint_drag(i, k, 1.0 - now.y)
		if not to_centres.is_empty():
			to_centre = to_centres[_centre_of[i]]
		var place := to_centre * (skeleton.get_bone_global_pose(j["bone"]) * (j["tail"] as Vector3))
		var moved := Vector3.ZERO if fresh else place - (j["was"] as Vector3)
		j["was"] = place
		# The engine adds the wind itself, unscaled: the gravity carries the difference.
		var fall: Vector3 = (push + j["gravity"]) * now.x - push
		if pull > STILL and length > STILL:
			fall += moved * trail(pull, j["keeps"], length, _data.reference_rate, n, m, now) / step
		var much := fall.length()
		_sim.set_joint_gravity(i, k, much)
		if much > STILL:
			_sim.set_joint_gravity_direction(i, k, fall / much)


## The cloth was put back to rest: nothing is under way any more.
func reset() -> void:
	_last = 0.0


## The share of the body's movement in this step that the cloth is pushed along, so that it trails as far behind a
## moving body as at the reference rate. `now` is what at_step() gave for the same numbers. 0 at the reference rate.
static func trail(pull: float, keeps: float, length: float, rate: float, n: float, m: float, now: Vector2) -> float:
	var behind := (1.0 - keeps) * length * rate / pull  # how far it trails, in steps of the body's movement
	return (n - now.y * m - behind * pull * now.x * n / (length * rate)) / n


## For a step `n` reference steps long that follows one of `m`: x = what the pull is multiplied with, y = the share of
## the last picture's movement that is kept. `pull` and `keeps` (1 - drag) are the numbers at the reference rate.
static func at_step(pull: float, keeps: float, length: float, rate: float, n: float, m: float) -> Vector2:
	if pull <= STILL or length <= STILL:
		# Nothing pulls back: only the brake.
		if keeps >= 1.0 - STILL:
			return Vector2(n, n / m)
		if keeps <= STILL:
			return Vector2(1.0, 0.0)
		return Vector2((1.0 - pow(keeps, n)) / (1.0 - keeps), pow(keeps, m) * (1.0 - pow(keeps, n)) / (1.0 - pow(keeps, m)))
	var back := length / (length + pull / rate)  # what one step leaves of the distance to rest
	if keeps <= STILL:
		var left := pow(back, n)
		return Vector2((1.0 / left - 1.0) * length * rate / (pull * n), 0.0)
	var decay := sqrt(back * keeps)
	var turn := back * (1.0 + keeps) / (decay + decay)  # the cosine of the angle per step; above 1 = it creeps, no swing
	var both: float  # what this step leaves of the distance, were the speed not kept
	var before: float  # what the step before adds
	if absf(turn - 1.0) < STILL:
		both = pow(decay, n) * (n + m) / m
		before = pow(decay, n + m) * n / m
	elif turn < 1.0:
		var angle := acos(turn)
		if (n + m) * angle > NEAR_HALF_TURN:
			m = minf(m, 1.0)
			n = maxf(NEAR_HALF_TURN / angle - m, STILL)
		both = pow(decay, n) * sin((n + m) * angle) / sin(m * angle)
		before = pow(decay, n + m) * sin(n * angle) / sin(m * angle)
	else:
		var angle := acosh(turn)
		both = pow(decay, n) * sinh((n + m) * angle) / sinh(m * angle)
		before = pow(decay, n + m) * sinh(n * angle) / sinh(m * angle)
	var stays := clampf(both - before, STILL, 1.0)
	return Vector2((1.0 / stays - 1.0) * length * rate / (pull * n), clampf(before / stays, 0.0, n / m))


func _find_joints() -> void:
	var skeleton := get_skeleton()
	for i in _data.chains.size():
		var c := _data.chains[i]
		var count := _sim.get_joint_count(i)
		for k in count:
			var bone := _sim.get_joint_bone(i, k)
			var tail := _data.tip_point(skeleton, bone, c)
			if k + 1 < count:
				tail = skeleton.get_bone_rest(_sim.get_joint_bone(i, k + 1)).origin
			var gravity: Vector3 = _data.gravity_direction * float(c["gravity"])
			_sim.set_joint_radius(i, k, c["radius"])
			_joints.append({
				"setting": i, "joint": k, "stiffness": float(c["stiffness"]), "keeps": 1.0 - float(c["drag"]),
				"gravity": gravity, "pull": float(c["stiffness"]) + gravity.length(), "length": tail.length(),
				"bone": bone, "tail": tail, "was": Vector3.ZERO,
			})
