extends GdUnitTestSuite
## The camera moves of normal attacks: stretched to the times a cue gives, and what they show from every party slot
## to every enemy slot, for small and tall heroes. The limits are test limits (Star Rail's own cameras, measured in
## docs/research/animation/results/F02), not game numbers.

const RIG_PATH := "res://content/presentation/camera/camera_rig.tres"
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const THROWN: Array[StringName] = [&"cast_front_follow", &"lob_shoulder_snap", &"heavy_low_blast"]
const MELEE: Array[StringName] = [&"strike_side", &"strike_side_heavy"]
## The camera runs along with the hero.
const RUNS: Array[StringName] = [&"run_side", &"run_side_low"]
const RUN_FRONT := 105.0  # degrees away from the hero's front, at most: beside him, never behind
const TOP := 1.7  # the top of a hero of size 1
const HERO_SIZES := [0.88, 1.0, 1.1]
const FRONT := {&"cast_front_follow": 56.0, &"lob_shoulder_snap": 125.0, &"heavy_low_blast": 75.0,
		&"strike_side": 75.0, &"strike_side_heavy": 75.0}  # degrees away from the hero's front, at most, until the release
const HEAD := 1.5  # metres above the feet of a hero of size 1
const FOE_CHEST := 1.2
const FOE_TOP := 1.8
const BLAST_HERO_MOST := 0.4  # share of the picture height: she is small against the fire
const FACE_FRONT := 25.0  # degrees away from the front, at most
const SIDE_HEAD := 0.1  # share of the picture height the head takes in the side shot, at least
const PARTY := 4
const FOES := 3

var _rig: CameraRig
var _config: BattlePresentationConfig


func before_test() -> void:
	_rig = load(RIG_PATH)
	_config = load(CONFIG_PATH)


func _home(center: Vector3, spacing: Vector3, count: int, slot: int) -> Vector3:
	return center + spacing * (slot - (count - 1) / 2.0)


## Runs `check` on the move for every pair of slots and every size: (label, move, hero, foe, size).
func _each_place(names: Array[StringName], check: Callable) -> void:
	for id in names:
		for p in PARTY:
			for e in FOES:
				for size: float in HERO_SIZES:
					check.call("%s slot %d to %d size %.2f" % [id, p, e, size], _rig.moves[id],
							_home(_config.party_center, _config.party_slot_spacing, PARTY, p),
							_home(_config.enemy_center, _config.enemy_slot_spacing, FOES, e), size)


func _pose(move: CameraMove, frame: float, hero: Vector3, foe: Vector3, size: float) -> CameraPose:
	var poses: Array[CameraPose] = []
	var pivots: Array[Vector3] = []
	for key in move.keys:
		var points := {CameraKey.Anchor.ACTOR: hero, CameraKey.Anchor.TARGET: foe}
		poses.append(key.pose_for(points[key.anchor], points[key.look_at], (foe - hero).normalized(), size))
		pivots.append(points[key.anchor])
	return CameraMove.sample(move.keys, poses, pivots, poses[0], frame / move.fps, move.fps)


## Where a point is on a 16:9 screen, 0 to 1 both ways; INF behind the camera.
func _on_screen(pose: CameraPose, point: Vector3) -> Vector2:
	var v := BattleCamera.transform_for(pose.position, pose.look, pose.roll).affine_inverse() * point
	if v.z >= -0.01:
		return Vector2.INF
	var f := 1.0 / tan(deg_to_rad(pose.fov) / 2.0)
	return Vector2(v.x * f / (16.0 / 9.0), -v.y * f) / -v.z / 2.0 + Vector2(0.5, 0.5)


func _inside(p: Vector2) -> bool:
	return p.x > 0.02 and p.x < 0.98 and p.y > 0.02 and p.y < 0.98


func test_every_move_is_in_the_rig_and_marks_its_release_and_hit() -> void:
	for id in THROWN + MELEE:
		assert_bool(_rig.moves.has(id)).override_failure_message("%s is not in the rig" % id).is_true()
		var move: CameraMove = _rig.moves[id]
		assert_array(move.validate()).is_empty()
		assert_array(move.marks.keys()).contains([&"release", &"hit"])
		assert_bool(move.heroes_only).is_true()


func test_the_hero_is_seen_from_the_front_or_side_while_acting() -> void:
	var bad := PackedStringArray()
	_each_place(THROWN + MELEE, func(label: String, move: CameraMove, hero: Vector3, foe: Vector3, size: float) -> void:
		for frame in range(move.keys[0].frame, move.marks[&"release"] + 1):
			var pose := _pose(move, frame, hero, foe, size)
			var seen := rad_to_deg(Vector2(foe.x - hero.x, foe.z - hero.z).angle_to(Vector2(pose.position.x - hero.x, pose.position.z - hero.z)))
			if absf(seen) > FRONT[_rig.moves.find_key(move)]:
				bad.append("%s frame %d: %d degrees from the front" % [label, frame, seen])
			if not _inside(_on_screen(pose, hero + Vector3.UP * HEAD * size)):
				bad.append("%s frame %d: the head is off screen" % [label, frame]))
	assert_str("\n".join(bad)).is_empty()


func test_the_camera_never_crosses_the_line_or_enters_a_body() -> void:
	var bad := PackedStringArray()
	_each_place(THROWN + MELEE, func(label: String, move: CameraMove, hero: Vector3, foe: Vector3, size: float) -> void:
		var way := (foe - hero).normalized()
		for frame in range(move.keys[0].frame, move.keys[-1].frame + 1):
			var at := _pose(move, frame, hero, foe, size).position
			if (at - hero).dot(way.cross(Vector3.UP)) <= 0.5:
				bad.append("%s frame %d: crosses the line" % [label, frame])
			if at.y < 0.3:
				bad.append("%s frame %d: in the floor" % [label, frame])
			for body: Vector3 in [hero, foe]:
				var room := 1.2 * (minf(size, 1.0) if body == hero else 1.0)  # a small hero is narrower too
				if Vector2(at.x - body.x, at.z - body.z).length() < room:
					bad.append("%s frame %d: inside a body" % [label, frame]))
	assert_str("\n".join(bad)).is_empty()


func test_the_enemy_is_in_the_picture_at_the_hit() -> void:
	var bad := PackedStringArray()
	_each_place(THROWN + MELEE, func(label: String, move: CameraMove, hero: Vector3, foe: Vector3, size: float) -> void:
		var spot := _on_screen(_pose(move, move.marks[&"hit"], hero, foe, size), foe + Vector3.UP * FOE_CHEST)
		if not _inside(spot):
			bad.append("%s: the enemy is at %s" % [label, spot]))
	assert_str("\n".join(bad)).is_empty()


# --- Shots for one moment: the thing that flies, a big blast, a face beside its prop -----------------------------------------

func test_the_shot_behind_a_flying_thing_shows_the_whole_enemy_from_its_mark_on() -> void:
	var bad := PackedStringArray()
	_each_place([&"flight_follow"], func(label: String, move: CameraMove, hero: Vector3, foe: Vector3, size: float) -> void:
		for frame in range(move.marks[&"there"], move.keys[-1].frame + 1):
			var pose := _pose(move, frame, hero, foe, size)
			for height in [0.1, FOE_TOP]:
				var spot := _on_screen(pose, foe + Vector3.UP * height)
				if not _inside(spot):
					bad.append("%s frame %d: %.1f m of the enemy is at %s" % [label, frame, height, spot]))
	assert_str("\n".join(bad)).is_empty()


func test_the_shot_of_a_big_blast_has_a_small_hero_and_room_for_the_fire() -> void:
	var bad := PackedStringArray()
	_each_place([&"blast_wide"], func(label: String, move: CameraMove, hero: Vector3, foe: Vector3, size: float) -> void:
		for frame in range(move.keys[0].frame, move.keys[-1].frame + 1):
			var pose := _pose(move, frame, hero, foe, size)
			var feet := _on_screen(pose, hero)
			var head := _on_screen(pose, hero + Vector3.UP * HEAD * size)
			if not _inside(feet) or not _inside(head) or not _inside(_on_screen(pose, foe + Vector3.UP * FOE_CHEST)):
				bad.append("%s frame %d: hero or enemy is out of the picture" % [label, frame])
			if feet.y - head.y > BLAST_HERO_MOST:
				bad.append("%s frame %d: the hero takes %.2f of the height" % [label, frame, feet.y - head.y]))
	assert_str("\n".join(bad)).is_empty()


func test_the_shot_of_a_face_beside_its_prop_sees_the_face_from_the_front() -> void:
	var bad := PackedStringArray()
	_each_place([&"face_beside"], func(label: String, move: CameraMove, hero: Vector3, foe: Vector3, size: float) -> void:
		for frame in range(move.keys[0].frame, move.keys[-1].frame + 1):
			var pose := _pose(move, frame, hero, foe, size)
			var spot := _on_screen(pose, hero + Vector3.UP * HEAD * size)
			var seen := rad_to_deg(Vector2(foe.x - hero.x, foe.z - hero.z).angle_to(Vector2(pose.position.x - hero.x, pose.position.z - hero.z)))
			if not _inside(spot) or absf(seen) > FACE_FRONT:
				bad.append("%s frame %d: the head is at %s, seen from %d degrees" % [label, frame, spot, seen]))
	assert_str("\n".join(bad)).is_empty()


## A hero who grips his sword and sinks low, his body turned to his right: from the crown to the hands, standing and
## crouching, a head tall enough to read. The camera hangs on his hips, so the points are counted from there.
func test_the_side_shot_holds_a_hero_who_stands_and_who_sinks_low() -> void:
	var bad := PackedStringArray()
	_each_place([&"side_low"], func(label: String, move: CameraMove, hero: Vector3, foe: Vector3, size: float) -> void:
		var way := (foe - hero).normalized()
		for key in move.keys:
			if key.follow != &"hips":
				bad.append("%s: it does not follow the hips" % label)
			for hips: float in [0.95, 0.45]:
				var up := Vector3.UP * hips * size
				var pose := key.pose_for(hero + up, foe + up, way, size)
				var crown := hero + Vector3.UP * (TOP if hips > 0.9 else 0.95) * size
				for point: Vector3 in [crown, hero + up, hero + up + way * 0.5 * size, hero + up - way * 0.5 * size]:
					if not _inside(_on_screen(pose, point)):
						bad.append("%s hips at %.2f: %s is at %s" % [label, hips, point - hero, _on_screen(pose, point)])
				var tall := absf(_on_screen(pose, crown).y - _on_screen(pose, crown - Vector3.UP * 0.22 * size).y)
				if tall < SIDE_HEAD:
					bad.append("%s hips at %.2f: the head is %.2f of the picture" % [label, hips, tall])
				var seen := rad_to_deg(Vector2(way.x, way.z).angle_to(Vector2(pose.position.x - hero.x, pose.position.z - hero.z)))
				if absf(seen) > FRONT[&"strike_side"]:
					bad.append("%s: seen from %d degrees" % [label, seen]))
	assert_str("\n".join(bad)).is_empty()


# --- A hero who runs to the enemy, or stands behind him -------------------------------------------------------------

## `check(label, pose, hero now, foe now, frame, move, size)` on every frame from the mark `there` to the hit, for a slow and a
## quick run, on the floor and with both fighters lifted into the air before the last blow.
func _each_run(check: Callable) -> void:
	_each_place(RUNS, func(label: String, move: CameraMove, hero: Vector3, foe: Vector3, size: float) -> void:
		for plan: Array in [[59, 45, 1.3, 0.0], [30, 24, 1.3, 0.0], [74, 30, 0.8, 1.5]]:  # hit, arrives, metres before the enemy, lifted
			var timed := move.timed({&"there": 12, &"hit": plan[0]} as Dictionary[StringName, int])
			var way := (foe - hero).normalized() * ((foe - hero).length() - float(plan[2]))
			for frame in range(12, int(plan[0]) + 1):
				var up := Vector3.UP * float(plan[3]) * clampf(inverse_lerp(plan[1], plan[0], frame), 0.0, 1.0)
				var now := hero + way * minf(frame / float(plan[1]), 1.0) + up
				check.call("%s hit %d frame %d" % [label, plan[0], frame], _pose(timed, frame, now, foe + up, size), now, foe + up, frame == plan[0], size))


func test_a_running_hero_is_whole_in_the_picture_all_the_way() -> void:
	var bad := PackedStringArray()
	_each_run(func(label: String, pose: CameraPose, hero: Vector3, foe: Vector3, hit: bool, size: float) -> void:
		for point: Vector3 in [hero, hero + Vector3.UP * TOP * size]:
			if not _inside(_on_screen(pose, point)):
				bad.append("%s: %.1f m of the hero is at %s" % [label, point.y, _on_screen(pose, point)])
		if hit and not (_inside(_on_screen(pose, foe)) and _inside(_on_screen(pose, foe + Vector3.UP * FOE_TOP))):
			bad.append("%s: the enemy is cut at the hit" % label))
	assert_str("\n".join(bad)).is_empty()


func test_the_running_camera_stays_beside_the_hero_and_out_of_the_bodies() -> void:
	var bad := PackedStringArray()
	_each_run(func(label: String, pose: CameraPose, hero: Vector3, foe: Vector3, _hit: bool, size: float) -> void:
		var way := Vector2(foe.x - hero.x, foe.z - hero.z)
		var to_camera := Vector2(pose.position.x - hero.x, pose.position.z - hero.z)
		if absf(rad_to_deg(way.angle_to(to_camera))) > RUN_FRONT or way.angle_to(to_camera) < 0.0:
			bad.append("%s: %d degrees from his front" % [label, rad_to_deg(way.angle_to(to_camera))])
		if pose.position.y < 0.3 or minf(to_camera.length(), Vector2(pose.position.x - foe.x, pose.position.z - foe.z).length()) < 1.2 * size:
			bad.append("%s: in the floor or in a body" % label))
	assert_str("\n".join(bad)).is_empty()


func test_the_run_moves_are_in_the_rig_and_run_along() -> void:
	for id in RUNS:
		var move: CameraMove = _rig.moves[id]
		assert_array(move.validate()).is_empty()
		assert_array(move.marks.keys()).contains_exactly([&"there", &"hit"])
		assert_bool(move.keys.all(func(key: CameraKey) -> bool: return key.follow == &"body")).is_true()
	assert_array(_rig.moves[&"past_foe"].validate()).is_empty()


## An enemy kicked into the air: from just before the punch up there both are whole in the picture, whether the hero
## still stands on the floor or has already jumped.
func test_a_launched_enemy_and_the_hero_below_him_are_whole() -> void:
	var bad := PackedStringArray()
	var move: CameraMove = _rig.moves[&"run_side_launch"]
	assert_array(move.validate()).is_empty()
	assert_array(move.marks.keys()).contains_exactly([&"there", &"hit"])
	_each_place([&"run_side_launch"], func(label: String, _m: CameraMove, home: Vector3, foe: Vector3, size: float) -> void:
		var way := (foe - home).normalized()
		var key := move.keys[-1]
		for lifted: float in [0.0, 1.5]:
			var hero := foe - way * 0.9 + Vector3.UP * lifted
			var pose := key.pose_for(foe, foe, way, size)
			for point: Vector3 in [hero, hero + Vector3.UP * TOP * size, foe + Vector3.UP * 1.8, foe + Vector3.UP * (1.8 + FOE_TOP)]:
				if not _inside(_on_screen(pose, point)):
					bad.append("%s, hero %.1f m up: %s is at %s" % [label, lifted, point - foe, _on_screen(pose, point)]))
	assert_str("\n".join(bad)).is_empty()


## A calm hero walks the last steps: from the first step to the blow both are seen from the side, head to knees.
func test_a_hero_who_walks_up_and_his_enemy_are_seen_from_head_to_knees() -> void:
	var bad := PackedStringArray()
	assert_array(_rig.moves[&"walk_side"].validate()).is_empty()
	_each_place([&"walk_side"], func(label: String, move: CameraMove, home: Vector3, foe: Vector3, size: float) -> void:
		var way := (foe - home).normalized()
		var key := move.keys[0]
		for gap: float in [2.4, 1.6, 0.9]:
			var hero := foe - way * gap
			var pose := key.pose_for(hero, foe, way, size)
			for point: Vector3 in [hero + Vector3.UP * 0.5 * size, hero + Vector3.UP * TOP * size, foe + Vector3.UP * 0.5, foe + Vector3.UP * FOE_TOP]:
				if not _inside(_on_screen(pose, point)):
					bad.append("%s, %.1f m apart: %s is at %s" % [label, gap, point - foe, _on_screen(pose, point)]))
	assert_str("\n".join(bad)).is_empty()


func test_a_hero_behind_the_enemy_stands_whole_in_front_of_him() -> void:
	var bad := PackedStringArray()
	_each_place([&"past_foe"], func(label: String, move: CameraMove, hero: Vector3, foe: Vector3, size: float) -> void:
		var way := (foe - hero).normalized()
		var points := {CameraKey.Anchor.TARGET: foe}
		var key := move.keys[0]
		var pose := key.pose_for(points[key.anchor], points[key.look_at], way, size)
		for past: float in [1.2, 1.9, 2.4]:
			var now := foe + way * past
			for point: Vector3 in [now, now + Vector3.UP * TOP * size, foe, foe + Vector3.UP * FOE_TOP]:
				if not _inside(_on_screen(pose, point)):
					bad.append("%s: %s is off the screen" % [label, point])
			if (pose.position - now).length() >= (pose.position - foe).length():
				bad.append("%s: the enemy is nearer than the hero" % label))
	assert_str("\n".join(bad)).is_empty()


# --- Stretching a move to a cue's times -----------------------------------------

func _keys_at(frames: Array[int]) -> CameraMove:
	var move := CameraMove.new()
	move.fps = 30
	for frame in frames:
		var key := CameraKey.new()
		key.frame = frame
		key.fov = 40.0
		move.keys.append(key)
	return move


func _frames(move: CameraMove) -> Array:
	return move.keys.map(func(k: CameraKey) -> int: return k.frame)


func test_keys_stretch_between_the_marks_and_keep_their_distance_after_the_last() -> void:
	var move := _keys_at([5, 10, 15, 20, 26])
	move.marks = {&"release": 10, &"hit": 20}
	var fitted := move.timed({&"release": 20, &"hit": 60} as Dictionary[StringName, int])
	assert_array(_frames(fitted)).is_equal([10, 20, 40, 60, 66])
	assert_dict(fitted.marks).is_equal({&"release": 20, &"hit": 60})
	assert_array(_frames(move)).override_failure_message("the shared move was changed").is_equal([5, 10, 15, 20, 26])


func test_a_squeezed_move_keeps_its_cuts_and_every_other_key_apart() -> void:
	var move := _keys_at([4, 10, 10, 12, 20])
	move.marks = {&"hit": 20}
	assert_array(_frames(move.timed({&"hit": 4} as Dictionary[StringName, int]))).is_equal([1, 2, 2, 3, 4])


func test_a_move_without_times_or_marks_is_the_same_move() -> void:
	var move := _keys_at([5, 10])
	assert_object(move.timed({&"hit": 8} as Dictionary[StringName, int])).is_same(move)
	move.marks = {&"hit": 10}
	assert_object(move.timed({} as Dictionary[StringName, int])).is_same(move)


func test_a_cues_times_are_read_and_wrong_ones_are_reported() -> void:
	var problems := PackedStringArray()
	assert_dict(CameraMove.times_of(["release 14", "hit 21"], problems)).is_equal({&"release": 14, &"hit": 21})
	assert_array(problems).is_empty()
	for lines: PackedStringArray in [["hitt 3"], ["hit"], ["hit x"], ["release 9", "hit 9"], ["release 0"]]:
		problems.clear()
		CameraMove.times_of(lines, problems)
		assert_array(problems).override_failure_message("%s was accepted" % lines).is_not_empty()


func test_a_camera_move_cue_may_carry_times_and_other_kinds_may_not() -> void:
	var line := MoveTimeline.new()
	line.fps = 30
	line.contact_frame = 21
	var cue := TimelineCue.new()
	cue.kind = &"camera_move"
	cue.name = &"cast_front_follow"
	cue.path = ["release 14", "hit 21"]
	line.cues.append(cue)
	assert_str("\n".join(line.validate())).not_contains("path").not_contains("camera time")
	cue.path = ["hitt 21"]
	assert_str("\n".join(line.validate())).contains("camera time")
	cue.path = ["hit 21"]
	cue.kind = &"camera_shot"
	assert_str("\n".join(line.validate())).contains("a path belongs to")


# --- The two new numbers of a key -------------------------------------------------

func test_an_even_turn_never_spins_when_the_look_point_passes_close() -> void:
	var from := CameraPose.make(Vector3(0, 1, 2), Vector3(-4, 1, 1.8), 0.0, 40.0)
	var to := CameraPose.make(Vector3(0, 1, 2), Vector3(4, 1, 1.8), 0.0, 40.0)
	var fastest := {true: 0.0, false: 0.0}
	for even: bool in fastest:
		var before := (from.look - from.position).normalized()
		for i in range(1, 21):
			var pose := CameraMove.leg(from, to, Vector3.ZERO, CameraKey.Path.LINE, CameraShot.Ease.LINEAR, i / 20.0, even)
			var now := (pose.look - pose.position).normalized()
			fastest[even] = maxf(fastest[even], rad_to_deg(before.angle_to(now)))
			before = now
	assert_float(fastest[true]).is_less(12.0)
	assert_float(fastest[false]).is_greater(40.0)


func test_look_ahead_does_not_change_with_the_distance_to_the_enemy() -> void:
	var key := CameraKey.new()
	key.look_ahead = 0.5
	key.look_height = 1.0
	for far: float in [4.0, 16.0]:
		assert_vector(key.pose_for(Vector3.ZERO, Vector3(far, 0, 0), Vector3.RIGHT, 1.2).look).is_equal_approx(Vector3(0.6, 1.2, 0), Vector3.ONE * 0.001)
