extends GdUnitTestSuite
## Framing test (B20): every camera shot of the rig, with 1, 3 and 5 enemies and every party slot,
## projected to the 1920x1080 screen and checked against the HUD boxes (content/presentation/hud_boxes.tres).
## The limits below (heights of a fighter, width band for the hero's head, roll bands) are test limits
## taken from the framing rules of docs/research/results/11-camera-direction-turn-based.md, not game numbers.

const RIG_PATH := "res://content/presentation/camera/camera_rig.tres"
const HUD_PATH := "res://content/presentation/hud_boxes.tres"
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const PARTY_SIZE := 4
const ENEMY_COUNTS := [1, 3, 5]
const FOE_HEAD := 1.9  # metres above the feet
const HERO_HEAD := 1.8
const HERO_CHEST := 1.3
const BIG_FOE := 1.6  # the biggest size a shot scales to (a boss)
const TALL_HERO := 1.15
const HERO_HEAD_X := Vector2(0.20, 0.35)  # the acting hero's head, share of screen width, on idle shots
const HORIZON_Y := Vector2(0.45, 0.70)  # enemies' feet, share of screen height, on the flat idle shot
const ROLL_OTHER := 5.0
## The attack moves and how many frames after their camera cue the hero's dash starts.
const STRIKES := {&"basic_strike": 0, &"light_strike": 0, &"heavy_strike": 6, &"light_shot": 0, &"heavy_shot": 6}

enum Kind { OVERVIEW, IDLE, PICK, ATTACK, ENEMY_TURN }
const KINDS := {&"overview": Kind.OVERVIEW, &"target_pick": Kind.PICK, &"attack_track": Kind.ATTACK,
		&"contact_punch": Kind.ATTACK, &"enemy_turn": Kind.ENEMY_TURN}

var _rig: CameraRig
var _hud: HudBoxes
var _config: BattlePresentationConfig


func before_test() -> void:
	_rig = load(RIG_PATH)
	_hud = load(HUD_PATH)
	_config = load(CONFIG_PATH)


## Where a unit stands: the battle's own spawn formula (Battle._spawn_side).
func _home(center: Vector3, spacing: Vector3, count: int, slot: int) -> Vector3:
	return center + spacing * (slot - (count - 1) / 2.0)


func _party_homes() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in PARTY_SIZE:
		out.append(_home(_config.party_center, _config.party_slot_spacing, PARTY_SIZE, i))
	return out


func _enemy_homes(count: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in count:
		out.append(_home(_config.enemy_center, _config.enemy_slot_spacing, count, i))
	return out


## Screen position in design pixels of a world point, or Vector2(-1e6, -1e6) when behind the camera.
func _project(pose: CameraPose, point: Vector3) -> Vector2:
	var t := BattleCamera.transform_for(pose.position, pose.look, pose.roll)
	var v := t.affine_inverse() * point
	if v.z >= -0.01:
		return Vector2(-1e6, -1e6)
	var size := Vector2(_hud.screen_size)
	var f := 1.0 / tan(deg_to_rad(pose.fov) / 2.0)
	var ndc := Vector2(v.x * f / (size.x / size.y), v.y * f) / -v.z
	return Vector2((ndc.x + 1.0) / 2.0 * size.x, (1.0 - ndc.y) / 2.0 * size.y)


## Why this screen point is bad ("" = fine): off screen (inside the margin) or under a HUD box.
func _problem(p: Vector2) -> String:
	var size := Vector2(_hud.screen_size)
	if p.x < _hud.margin or p.y < _hud.margin or p.x > size.x - _hud.margin or p.y > size.y - _hud.margin:
		return "off screen at (%d, %d)" % [p.x, p.y]
	var under := _hud.covering(p)
	if not under.is_empty():
		return "under %s at (%d, %d)" % [under[0], p.x, p.y]
	return ""


func _check_foe(out: PackedStringArray, label: String, pose: CameraPose, feet: Vector3, who: String) -> void:
	for part in [["feet", 0.0], ["head", FOE_HEAD]]:
		var why := _problem(_project(pose, feet + Vector3.UP * part[1]))
		if not why.is_empty():
			out.append("%s: %s %s %s" % [label, who, part[0], why])


## The hero's head and chest must be clear; the feet may sit behind the cards.
func _check_hero(out: PackedStringArray, label: String, pose: CameraPose, feet: Vector3, who: String, idle: bool) -> void:
	for part in [["chest", HERO_CHEST], ["head", HERO_HEAD]]:
		var why := _problem(_project(pose, feet + Vector3.UP * part[1]))
		if not why.is_empty():
			out.append("%s: %s %s %s" % [label, who, part[0], why])
	if idle:
		var head := _project(pose, feet + Vector3.UP * HERO_HEAD)
		var share := head.x / _hud.screen_size.x
		if share < HERO_HEAD_X.x or share > HERO_HEAD_X.y:
			out.append("%s: %s head at %.2f of the width, wanted %.2f to %.2f" % [label, who, share, HERO_HEAD_X.x, HERO_HEAD_X.y])


## Every framing the shot is used for, as a list of failure lines.
func _failures(shot_name: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	var shot := _rig.shot(shot_name)
	var kind: Kind = KINDS.get(shot_name, Kind.IDLE)
	var party := _party_homes()
	var lunge := _config.lunge_fraction
	for n in ENEMY_COUNTS:
		var foes := _enemy_homes(n)
		var foe_centre := BattleCamera.centroid(foes)
		match kind:
			Kind.OVERVIEW:
				var pose := DirectorPose.pose(shot, BattleCamera.centroid(party), foe_centre, Vector3.ZERO, false)
				var label := "%s, %d enemies" % [shot_name, n]
				for j in n:
					_check_foe(out, label, pose, foes[j], "enemy %d" % j)
				for i in PARTY_SIZE:  # outside a hero's turn the whole team is on screen
					_check_hero(out, label, pose, party[i], "hero %d" % i, false)
			Kind.IDLE, Kind.PICK:
				for i in PARTY_SIZE:
					for pick in (n if kind == Kind.PICK else 1):
						var pose := DirectorPose.pose(shot, party[i], foe_centre, foes[pick], kind == Kind.PICK)
						var label := "%s, %d enemies, hero %d%s" % [shot_name, n, i, (", aiming enemy %d" % pick) if kind == Kind.PICK else ""]
						_check_hero(out, label, pose, party[i], "hero", kind == Kind.IDLE)
						for j in n:
							_check_foe(out, label, pose, foes[j], "enemy %d" % j)
			Kind.ATTACK:
				for i in PARTY_SIZE:
					for t in n:
						var pose := DirectorPose.pose(shot, party[i], foe_centre, foes[t], true)
						var label := "%s, %d enemies, hero %d hits enemy %d" % [shot_name, n, i, t]
						_check_hero(out, label, pose, party[i].lerp(foes[t], lunge), "hero (dashing)", false)
						for j in range(maxi(t - 1, 0), mini(t + 2, n)):
							_check_foe(out, label, pose, foes[j], "enemy %d" % j)
			Kind.ENEMY_TURN:
				for j in n:  # behind the whole party, all four on screen
					var pose := DirectorPose.pose(shot, BattleCamera.centroid(party), foes[j], Vector3.ZERO, false)
					var label := "%s, %d enemies, enemy %d acts" % [shot_name, n, j]
					_check_foe(out, label, pose, foes[j], "attacker")
					for i in PARTY_SIZE:
						_check_hero(out, label, pose, party[i], "hero %d" % i, false)
	return out


func test_every_shot_keeps_the_fighters_on_screen_and_off_the_hud() -> void:
	var bad := PackedStringArray()
	for shot_name in _rig.shots:
		bad.append_array(_failures(shot_name))
	assert_array(bad).override_failure_message("%d framings break the limits:\n%s" % [bad.size(), "\n".join(bad)]).is_empty()


func test_shot_roll_stays_in_its_band() -> void:
	for shot_name in _rig.shots:
		var roll := _rig.shot(shot_name).roll_degrees
		assert_float(absf(roll)).override_failure_message("%s roll %s" % [shot_name, roll]).is_less_equal(ROLL_OTHER)


## A 1.6x enemy and a 1.15x hero: the three resting shots scale with them, and the tallest head
## stays below the top HUD boxes.
func test_big_and_tall_fighters_keep_their_heads_under_the_top_hud() -> void:
	var bad := PackedStringArray()
	var top := 0.0  # the lower edge of the boxes along the top of the screen
	for box: Rect2 in _hud.boxes.values():
		if box.position.y < _hud.screen_size.y * 0.1:
			top = maxf(top, box.end.y)
	var party := _party_homes()
	for n in ENEMY_COUNTS:
		var foes := _enemy_homes(n)
		var centre := BattleCamera.centroid(foes)
		for j in n:
			var foe_head := foes[j] + Vector3.UP * FOE_HEAD * BIG_FOE
			var shown: Array = []  # [label, pose, heads]
			for i in PARTY_SIZE:
				var hero_head := party[i] + Vector3.UP * HERO_HEAD * TALL_HERO
				for shot_name: StringName in [_rig.idle_shot, &"target_pick"]:
					var shot := _rig.shot(shot_name)
					var size := _rig.size_scale(HERO_HEAD * TALL_HERO) if shot.size_from != CameraShot.SizeFrom.NONE else 1.0
					var pose := DirectorPose.pose(shot, party[i], centre, foes[j], shot_name == &"target_pick", size)
					shown.append(["%s, hero %d" % [shot_name, i], pose, [hero_head, foe_head]])
			var enemy_shot := _rig.shot(&"enemy_turn")
			var big := _rig.size_scale(FOE_HEAD * BIG_FOE) if enemy_shot.size_from != CameraShot.SizeFrom.NONE else 1.0
			var heads: Array = [foe_head]
			for i in PARTY_SIZE:
				heads.append(party[i] + Vector3.UP * HERO_HEAD * TALL_HERO)
			shown.append(["enemy_turn", DirectorPose.pose(enemy_shot, BattleCamera.centroid(party), foes[j], Vector3.ZERO, false, big), heads])
			for entry in shown:
				for head: Vector3 in entry[2]:
					var p := _project(entry[1], head)
					var why := _problem(p)
					if not why.is_empty() or p.y <= top:
						bad.append("%s, %d enemies, enemy %d: head at (%d, %d) %s" % [entry[0], n, j, p.x, p.y, why])
	assert_array(bad).override_failure_message("%d heads break the limit:\n%s" % [bad.size(), "\n".join(bad)]).is_empty()


## A turn passes between a hero's idle shot and the enemy turn shot as a glide, not a cut.
func test_hero_and_enemy_turns_are_within_one_glide() -> void:
	var party := _party_homes()
	for n in ENEMY_COUNTS:
		var foes := _enemy_homes(n)
		for i in PARTY_SIZE:
			var idle := DirectorPose.pose(_rig.shot(_rig.idle_shot), party[i], BattleCamera.centroid(foes), Vector3.ZERO, false)
			for j in n:
				var enemy := DirectorPose.pose(_rig.shot(&"enemy_turn"), BattleCamera.centroid(party), foes[j], Vector3.ZERO, false)
				assert_float(idle.position.distance_to(enemy.position)).is_less_equal(_rig.glide_max_metres)
				var turn := rad_to_deg((idle.look - idle.position).angle_to(enemy.look - enemy.position))
				assert_float(turn).is_less_equal(_rig.glide_max_degrees)


## The flatter idle candidate also puts the enemies' feet across the middle of the screen.
func test_the_flat_idle_candidate_puts_the_enemies_across_the_middle() -> void:
	var shot := _rig.shot(&"idle_flat")
	assert_object(shot).is_not_null()
	for n in ENEMY_COUNTS:
		var foes := _enemy_homes(n)
		for i in PARTY_SIZE:
			var pose := DirectorPose.pose(shot, _party_homes()[i], BattleCamera.centroid(foes), Vector3.ZERO, false)
			var sum := 0.0
			for f in foes:
				sum += _project(pose, f).y
			var share: float = sum / n / _hud.screen_size.y
			assert_float(share).override_failure_message("%d enemies, hero %d: feet at %.2f of the height" % [n, i, share]).is_between(HORIZON_Y.x, HORIZON_Y.y)


func test_the_hud_boxes_are_valid_data() -> void:
	assert_array(_hud.validate()).is_empty()
	assert_int(_hud.boxes.size()).is_greater(3)


## The attack moves, from the idle shot through every key to the hold, for every hero slot and target
## with 1, 3 and 5 enemies, normal and boss sized: the acting hero's head and chest and the target's
## head and feet stay on screen and clear of the HUD boxes, the hero left of the target. A melee hero
## dashes (move name ending in _strike), a shooter is taken at home.
func test_the_attack_moves_keep_hero_and_target_in_frame() -> void:
	var bad := PackedStringArray()
	for move_name: StringName in STRIKES:
		for party_size in [1, PARTY_SIZE]:  # a rehearsal has one hero, in the centre slot
			for n in ENEMY_COUNTS:
				var foes := _enemy_homes(n)
				for i in party_size:
					var hero := _home(_config.party_center, _config.party_slot_spacing, party_size, i)
					for t in n:
						for big: float in [1.0, BIG_FOE]:
							var label := "%s, %d heroes, %d enemies, hero %d hits enemy %d x%.1f" % [move_name, party_size, n, i, t, big]
							_move_failures(bad, label, move_name, hero, foes, t, big)
	assert_array(bad).override_failure_message("%d attack move framings break the limits:\n%s" % [bad.size(), "\n".join(bad)]).is_empty()


## Where the dashing hero stands `t` seconds after the travel cue: CombatantView.move_to's tween
## (a short step back, then a back-eased run to the lunge point), numbers from motion_smoothing.tres.
func _dash_position(home: Vector3, foe: Vector3, t: float) -> Vector3:
	var smooth := load("res://content/animation_map/motion_smoothing.tres") as MotionSmoothing
	var lunge_at := home.lerp(foe, _config.lunge_fraction)
	var back_at := home - (lunge_at - home) * smooth.anticipation_distance
	if t < smooth.anticipation_time:
		return home.lerp(back_at, sin(t / smooth.anticipation_time * PI / 2.0))
	var q := minf((t - smooth.anticipation_time) / _config.lunge_duration, 1.0)
	var c1 := 1.70158  # Godot's TRANS_BACK overshoot constant
	var back_ease := 1.0 + (c1 + 1.0) * pow(q - 1.0, 3.0) + c1 * pow(q - 1.0, 2.0)
	return back_at.lerp(lunge_at, back_ease)


func _move_failures(out: PackedStringArray, label: String, move_name: StringName, hero_home: Vector3, foes: Array[Vector3], t: int, big: float) -> void:
	var move := _rig.move(move_name)
	var foe_home := foes[t]
	var facing := (foe_home - hero_home).normalized()
	var poses: Array[CameraPose] = []
	var pivots: Array[Vector3] = []
	for key in move.keys:
		var points := {CameraKey.Anchor.ACTOR: hero_home, CameraKey.Anchor.TARGET: foe_home}
		var height := HERO_HEAD if key.size_from == CameraShot.SizeFrom.ACTOR else FOE_HEAD * big
		poses.append(key.pose_for(points[key.anchor], points[key.look_at], facing, _rig.size_scale(height)))
		pivots.append(points[key.anchor])
	var start := DirectorPose.pose(_rig.shot(_rig.idle_shot), hero_home, BattleCamera.centroid(foes), Vector3.ZERO, false)
	var melee := String(move_name).ends_with("_strike")
	# The dash begins on the timeline's travel cue, this long after the move's own cue.
	var dash_from: float = STRIKES[move_name] / float(move.fps)
	var last: int = move.keys[move.keys.size() - 1].frame
	var smooth := load("res://content/animation_map/motion_smoothing.tres") as MotionSmoothing
	for frame in last + 1:
		var at := frame / float(move.fps)
		var pose := CameraMove.sample(move.keys, poses, pivots, start, at, move.fps)
		var feet := hero_home
		if melee and at >= dash_from:
			feet = _dash_position(hero_home, foe_home, at - dash_from)
		var here := "%s, frame %d" % [label, frame]
		# The dash rocks the hero back for a moment first; a move heading forward can't follow that.
		var wind_back := melee and at > dash_from and at - dash_from < smooth.anticipation_time
		if not wind_back:
			_check_hero(out, here, pose, feet, "hero", false)
		# The boss-sized target may leave the frame while the camera is still on its way in.
		if frame >= move.keys[0].frame:
			for part: float in [0.0, FOE_HEAD * big]:
				var why := _problem(_project(pose, foe_home + Vector3.UP * part))
				if not why.is_empty():
					out.append("%s: target at %.1f m %s" % [here, part, why])
			if _project(pose, feet + Vector3.UP * HERO_HEAD).x >= _project(pose, foe_home + Vector3.UP * FOE_HEAD * big).x:
				out.append("%s: the hero is right of the target" % here)


## The director's own pose for a shot, so the test frames exactly as the game does.
class DirectorPose extends RefCounted:
	static func pose(shot: CameraShot, anchor: Vector3, toward: Vector3, focus: Vector3, has_focus: bool, size := 1.0) -> CameraPose:
		var ctx := CameraDirector.Context.make(anchor, toward, focus, has_focus)
		ctx.size = size
		return CameraDirector.pose_for(shot, ctx)
