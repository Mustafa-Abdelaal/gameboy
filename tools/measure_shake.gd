extends SceneTree
## Measures how far the battle camera's shake moves the picture (B11, one shake budget).
## Run: tools/godot.sh headless --script res://tools/measure_shake.gd
## The metric functions are static so the camera tests use exactly the same numbers.
##
## Setup: the real camera_rig.tres, the actor_idle shot, hero at the origin, enemies 8 m away on +x,
## sway off so only the shake shows. Each scenario plays 1.0 s at 60 fps.
## Peaks: `focus` = degrees the base look point strays from the middle of the view, `edge` = degrees
## a point at the right screen edge (at focus depth) moves in the view (this catches roll),
## `roll` = extra roll in degrees on top of the shot's.

const RIG_PATH := "res://content/presentation/camera/camera_rig.tres"
const FEEDBACK_PATH := "res://content/presentation/feedback.tres"
const STEP := 1.0 / 60.0  # tune-ok
const SECONDS := 1.0  # tune-ok


## Angle in degrees between the directions to world point `p` seen from camera pose a and pose b
## (each in its own camera axes): how far the point moved in the view.
static func view_angle(a: CameraPose, b: CameraPose, p: Vector3) -> float:
	var ta := BattleCamera.transform_for(a.position, a.look, a.roll)
	var tb := BattleCamera.transform_for(b.position, b.look, b.roll)
	var la := (ta.affine_inverse() * p).normalized()
	var lb := (tb.affine_inverse() * p).normalized()
	return rad_to_deg(la.angle_to(lb))


## The point at the right edge of the unshaken view, at the depth of the look point.
static func edge_point(base: CameraPose) -> Vector3:
	var t := BattleCamera.transform_for(base.position, base.look, base.roll)
	var depth := base.position.distance_to(base.look)
	var half := tan(deg_to_rad(base.fov * 0.5)) * depth  # vertical half height
	return base.position - t.basis.z * depth + t.basis.x * half * (16.0 / 9.0)  # tune-ok


## Plays `seconds` of game time in steps and returns {focus, edge, roll} peaks. `director` must
## already have its shot, sway off and the hit started.
static func play(director: CameraDirector, seconds: float, step: float) -> Dictionary:
	var peaks := {"focus": 0.0, "edge": 0.0, "roll": 0.0}
	var n := int(round(seconds / step))
	for i in n:
		director.advance(step)
		var base := director.base_pose()
		var fin := director.final_pose()
		peaks["focus"] = maxf(peaks["focus"], view_angle(base, fin, base.look))
		peaks["edge"] = maxf(peaks["edge"], view_angle(base, fin, edge_point(base)))
		peaks["roll"] = maxf(peaks["roll"], absf(fin.roll - base.roll))
	return peaks


static func make_director(host: Node, rig: CameraRig) -> Array:
	var cam := Camera3D.new()
	host.add_child(cam)
	var dir := CameraDirector.new()
	host.add_child(dir)
	dir.setup(cam, rig)
	dir.set_sway(false)
	var ctx := CameraDirector.Context.make(Vector3.ZERO, Vector3(8, 0, 0))
	dir.cut_to(rig.shot(&"actor_idle"), ctx)
	return [dir, cam]


## One scenario ("crit", "heavy", "light"): the hit as the code fires it today.
static func scenario(host: Node, name: String) -> Dictionary:
	var rig := load(RIG_PATH) as CameraRig
	var lib := load(FEEDBACK_PATH) as FeedbackLibrary
	var made := make_director(host, rig)
	var dir: CameraDirector = made[0]
	var cam: Camera3D = made[1]
	var world_dir := cam.global_basis.x.normalized()
	# Since B11 a timeline hit fires only the tier's trauma (the punch no longer doubles it).
	match name:
		"crit":
			dir.shake_tier(lib, FeedbackLibrary.Tier.CRIT, world_dir)
		"heavy":
			dir.shake_tier(lib, FeedbackLibrary.Tier.HEAVY, world_dir)
		_:
			dir.shake_tier(lib, FeedbackLibrary.Tier.LIGHT, world_dir)
	var peaks := play(dir, SECONDS, STEP)
	dir.queue_free()
	cam.queue_free()
	return peaks


func _initialize() -> void:
	await process_frame
	var rig := load(RIG_PATH) as CameraRig
	var ctx := CameraDirector.Context.make(Vector3.ZERO, Vector3(8, 0, 0))
	var pose := CameraDirector.pose_for(rig.shot(&"actor_idle"), ctx)
	print("shot actor_idle, camera to look point: %.2f m, fov %.1f" % [pose.position.distance_to(pose.look), pose.fov])
	for name in ["light", "heavy", "crit"]:
		var p := scenario(root, name)
		print("%s: focus %.3f deg, edge %.3f deg, roll %.3f deg" % [name, p["focus"], p["edge"], p["roll"]])
	quit(0)
