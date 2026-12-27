extends RefCounted
## Where the battle's camera stands during a clip, worked out without a battle: the same rig, the same camera move
## and the same way home as in the game (CameraMove, CameraDirector). The hero stands at the origin and faces +Z,
## the enemy stands as far away as in content/presentation/battle_presentation.tres. Used by sheet.gd (view "battle").
## Args: --cam-move=<name in the rig, empty = the resting view> --cam-times="release 14,hit 21,home 25"
##   --cam-start=<second of the clip in which the move starts>
##   --cam-dash=<from second>,<to second>,<share of the way, 0 = the battle's own>  a hero who runs to the enemy
##   --cam-path="<second>,<metres to the enemy>,<metres up>;..."  a hero who goes the way of the form's G rows
##   --cam-enemy=<metres>  how far the form puts the enemy (empty = as in the battle's data)

const PRESENTATION := "res://content/presentation/battle_presentation.tres"
const RATE := 60


## One pose per 1/60 s of the clip, seen from the hero (a dash moves the camera back, not the hero), or empty
## (and an error printed) when the rig has no such move.
static func poses(args: Dictionary, height: float, length: float) -> Array[CameraPose]:
	var out: Array[CameraPose] = []
	var config := load(PRESENTATION) as BattlePresentationConfig
	var rig := config.camera_rig
	var between := config.enemy_center - config.party_center
	between.y = 0.0
	var enemy := Vector3(0, 0, float(args.get("cam-enemy", between.length())))
	var size := rig.size_scale(height)
	var rest := rig.shot(CameraRig.IDLE_NAME)
	var ctx := CameraDirector.Context.make(Vector3.ZERO, enemy)
	ctx.size = 1.0 if rest.size_from == CameraShot.SizeFrom.NONE else size
	var home := CameraDirector.pose_for(rest, ctx)
	var move_name := StringName(args.get("cam-move", ""))
	var move: CameraMove = null
	var times := CameraMove.times_of(PackedStringArray(String(args.get("cam-times", "")).split(",", false)))
	if move_name != &"":
		move = rig.move(move_name)
		if move == null:
			printerr("wired_camera: the rig has no camera move '", move_name, "'")
			return out
		move = move.timed(times)
	var start := float(args.get("cam-start", 0.0))
	var back := INF
	if move != null:
		back = start + (float(times[&"home"]) / move.fps if times.has(&"home") else move.duration())
	var dash := String(args.get("cam-dash", "")).split_floats(",", false)
	var path: Array[Vector3] = []  # second, metres to the enemy, metres up
	for spot in String(args.get("cam-path", "")).split(";", false):
		var v := spot.split_floats(",")
		path.append(Vector3(v[0], v[1], v[2]))
	var pose := home.copy()
	var speed := CameraPose.make(Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
	var from := home.copy()
	var step := 1.0 / RATE
	for i in ceili(length * RATE) + 1:
		var t := i * step
		var hero := Vector3.ZERO  # where his run has taken him
		if dash.size() == 3:
			var share := dash[2] if dash[2] > 0.0 else config.lunge_fraction
			var gone := clampf(inverse_lerp(dash[0], maxf(dash[1], dash[0] + step), t), 0.0, 1.0)
			if t > back:
				gone = 1.0 - clampf((t - back) / maxf(config.lunge_return_duration, step), 0.0, 1.0)
			hero = enemy * share * gone
		elif not path.is_empty():
			hero = _on_path(path, t)
		if move != null and t >= start and t < back:
			var before := pose
			var key_poses: Array[CameraPose] = []
			var pivots: Array[Vector3] = []
			for key in move.keys:
				var runs := key.follow == &"body" and not key.follow_look_only  # a key that runs along with him
				var anchor := _point(key.anchor, enemy, hero if runs else Vector3.ZERO)
				key_poses.append(key.pose_for(anchor, _point(key.look_at, enemy, hero if runs else Vector3.ZERO), Vector3.BACK,  # +Z
						1.0 if key.size_from == CameraShot.SizeFrom.NONE else size))
				pivots.append(anchor)
			pose = CameraMove.sample(move.keys, key_poses, pivots, home, t - start, move.fps, move.flows)
			speed = CameraPose.make((pose.position - before.position) / step, (pose.look - before.look) / step,
					(pose.roll - before.roll) / step, (pose.fov - before.fov) / step)
			from = pose.copy()
		elif t >= back:
			if rest.ease == CameraShot.Ease.SPRING and rest.blend_time > 0.0:
				pose = pose.copy()
				CameraDirector.spring_step(pose, speed, home, CameraShot.SPRING_SETTLE / rest.blend_time, step)
			else:
				pose = CameraDirector.blended(from, home, rest, t - back, rest.blend_time)
		var seen := pose.copy()
		seen.position -= hero
		seen.look -= hero
		out.append(seen)
	return out


## Where the hero is at a second: straight lines between the spots of the path.
static func _on_path(path: Array[Vector3], t: float) -> Vector3:
	var at := path[0]
	for spot in path:
		if spot.x > t:
			at = at.lerp(spot, inverse_lerp(at.x, spot.x, t)) if spot.x > at.x else spot
			break
		at = spot
	return Vector3(0.0, at.z, at.y)


static func _point(kind: CameraKey.Anchor, enemy: Vector3, hero: Vector3) -> Vector3:
	return hero if kind == CameraKey.Anchor.ACTOR or kind == CameraKey.Anchor.PARTY_CENTRE else enemy
