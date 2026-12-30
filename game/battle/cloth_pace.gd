class_name ClothPace
extends RefCounted
## Keeps spring cloth swinging the same at 30, 60 or 144 pictures a second and in slow motion.
## Godot's SpringBoneSimulator3D brakes a joint once per picture, whatever the picture's length, so the same numbers
## swing far at 30 pictures a second and hardly at all at 144. The numbers of a SkirtPhysicsData are meant for its
## `reference_rate`; before every advance this works out the numbers that give the same swing for a step of this length.
##
## How: one joint near its rest is a damped swing. Per reference step it keeps a share `keeps` of its speed and the pull
## brings it back by the share `back`; from those two come the swing's decay and angle per step, and from these the two
## numbers for a step `n` times as long after one of `m` times (both 1 = exactly the numbers in the data).

## Closer than this to zero there is nothing to divide by.
const STILL := 0.0001  # tune-ok
## Radians of a swing: a longer picture skips the swing and just settles.
const NEAR_HALF_TURN := 3.0  # tune-ok

var _sim: SpringBoneSimulator3D
var _data: SkirtPhysicsData
var _joints: Array[Dictionary] = []  # setting, joint, pull (stiffness and gravity together), stiffness, keeps, gravity, length
var _last := 0.0  # the step before this one, in reference steps; 0 = none yet


static func create(sim: SpringBoneSimulator3D, data: SkirtPhysicsData) -> ClothPace:
	var pace := ClothPace.new()
	pace._sim = sim
	pace._data = data
	for i in data.chains.size():
		sim.set_individual_config(i, true)
	return pace


## Call right before the skeleton advances by `step` seconds.
func prepare(step: float) -> void:
	if step <= 0.0:
		return
	if _joints.is_empty():
		_find_joints()
	var n := step * _data.reference_rate
	var m := _last if _last > 0.0 else n
	_last = n
	var push := _sim.external_force
	for j in _joints:
		var now := at_step(j["pull"], j["keeps"], j["length"], _data.reference_rate, n, m)
		var share := now.x
		var i: int = j["setting"]
		var k: int = j["joint"]
		_sim.set_joint_stiffness(i, k, j["stiffness"] * share)
		_sim.set_joint_drag(i, k, 1.0 - now.y)
		# The engine adds the wind itself, unscaled: the gravity carries the difference.
		var fall: Vector3 = (push + j["gravity"]) * share - push
		var much := fall.length()
		_sim.set_joint_gravity(i, k, much)
		if much > STILL:
			_sim.set_joint_gravity_direction(i, k, fall / much)


## The cloth was put back to rest: nothing is under way any more.
func reset() -> void:
	_last = 0.0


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
	var skeleton := _sim.get_skeleton()
	if skeleton == null:
		return
	for i in _data.chains.size():
		var c := _data.chains[i]
		var count := _sim.get_joint_count(i)
		for k in count:
			var length := _data.tip_length(c)
			if k + 1 < count:
				length = skeleton.get_bone_rest(_sim.get_joint_bone(i, k + 1)).origin.length()
			var gravity: Vector3 = _data.gravity_direction * float(c["gravity"])
			_sim.set_joint_radius(i, k, c["radius"])
			_joints.append({
				"setting": i, "joint": k, "stiffness": float(c["stiffness"]), "keeps": 1.0 - float(c["drag"]),
				"gravity": gravity, "pull": float(c["stiffness"]) + gravity.length(), "length": length,
			})
