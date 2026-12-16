extends SceneTree
## The rehearsal check of camera moves (B18): an orbit around Welt's slot stays on its circle while
## shake and a field-of-view kick layer on top.
## Run: tools/godot.sh headless --script res://tools/measure_camera_move.gd
##
## It starts the real battle scene in rehearsal mode for Welt (RunSetup.rehearse_hero, as the
## --rehearse=welt user arg does), waits until the battle is up, builds an ORBIT camera move in
## code (a check fixture, not game content: 160 degrees around Welt's slot at 3 m, 30 frames),
## plays it through the battle's own CameraDirector, and at the half-way point adds a heavy trauma
## and a field-of-view kick. Sway is switched off so only the two layers under test show.
## Prints: the closest and farthest flat distance of the BASE pose from the pivot, the peak shake
## angle between base and final pose, and the peak field-of-view offset.
## Pass: distance within 0.02 m of the radius, shake and fov offsets above zero. Exit 1 otherwise.

const Measure := preload("res://tools/measure_shake.gd")
const BATTLE_SCENE := "res://game/battle/battle.tscn"
const HERO := &"welt"
const RADIUS := 3.0  # tune-ok
const TURN_DEGREES := 160.0  # tune-ok
const MOVE_FRAMES := 30  # tune-ok
const TOLERANCE := 0.02  # tune-ok
const TRAUMA := 1.0  # tune-ok
const FOV_KICK := -6.0  # tune-ok
const KICK_TIME := 0.4  # tune-ok
const MAX_WAIT_FRAMES := 1800  # tune-ok
const SETTLE_FRAMES := 30  # tune-ok


static func make_key(frame: int, back: float, side: float, fov: float, path: CameraKey.Path) -> CameraKey:
	var k := CameraKey.new()
	k.frame = frame
	k.anchor = CameraKey.Anchor.ACTOR
	k.look_at = CameraKey.Anchor.TARGET
	k.back = back
	k.side = side
	k.height = 1.6  # tune-ok
	k.look_height = 1.0  # tune-ok
	k.look_share = 0.3  # tune-ok
	k.fov = fov
	k.path = path
	k.ease = CameraShot.Ease.SINE_IN_OUT
	return k


## The check's orbit: from straight behind the actor round `turn_degrees` at `radius` metres.
static func make_orbit(radius: float, turn_degrees: float, frames: int) -> CameraMove:
	var a := deg_to_rad(turn_degrees)
	var m := CameraMove.new()
	m.fps = 30  # tune-ok
	m.keys.assign([
		make_key(0, radius, 0.0, 40.0, CameraKey.Path.LINE),  # tune-ok
		make_key(frames, radius * cos(a), radius * sin(a), 48.0, CameraKey.Path.ORBIT)])  # tune-ok
	return m


func _initialize() -> void:
	RunSetup.rehearse_hero = HERO
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	root.add_child(battle)
	var frames := 0
	while frames < MAX_WAIT_FRAMES and not _battle_is_up(battle):
		await process_frame
		frames += 1
	if not _battle_is_up(battle):
		printerr("measure_camera_move: FAILED, the rehearsal battle did not come up in %d frames" % MAX_WAIT_FRAMES)
		quit(1)
		return
	for i in SETTLE_FRAMES:
		await process_frame
	var director: CameraDirector = battle._director
	var hero: Combatant = battle.sim.party[0]
	var foe: Combatant = battle.sim.enemies[0]
	var pivot: Vector3 = battle.views[hero.key].home_position
	director.set_sway(false)
	print("battle up after %d frames: hero %s at %s, enemy at %s" % [frames, hero.key, pivot, battle.views[foe.key].home_position])
	var move := make_orbit(RADIUS, TURN_DEGREES, MOVE_FRAMES)
	director.play_move(move, hero, null, foe)
	var low := INF
	var high := 0.0
	var turn := 0.0
	var fov_gap := 0.0
	var half := move.duration() * 0.5
	var layered := false
	var samples := 0
	while director.is_moving() and samples < MAX_WAIT_FRAMES:
		await process_frame
		samples += 1
		if not layered and director._move_age >= half:
			layered = true
			director.add_trauma(TRAUMA, Vector2.RIGHT)
			director.fov_kick(FOV_KICK, KICK_TIME)
		var base := director.base_pose()
		var fin := director.final_pose()
		var d := Vector2(base.position.x - pivot.x, base.position.z - pivot.z).length()
		low = minf(low, d)
		high = maxf(high, d)
		turn = maxf(turn, Measure.view_angle(base, fin, base.look))
		fov_gap = maxf(fov_gap, absf(fin.fov - base.fov))
	print("orbit: radius %.2f m, turn %.0f deg, %d frames, %d samples" % [RADIUS, TURN_DEGREES, MOVE_FRAMES, samples])
	print("base distance from pivot: min %.3f m, max %.3f m" % [low, high])
	print("peak shake angle between base and final pose: %.3f deg" % turn)
	print("peak field-of-view offset: %.3f deg" % fov_gap)
	var ok := samples > 0 and absf(low - RADIUS) <= TOLERANCE and absf(high - RADIUS) <= TOLERANCE and turn > 0.0 and fov_gap > 0.0
	print("measure_camera_move: %s" % ("PASSED" if ok else "FAILED"))
	RunSetup.rehearse_hero = &""
	battle.queue_free()
	quit(0 if ok else 1)


func _battle_is_up(battle: Node) -> bool:
	if battle.sim == null or battle.sim.party.is_empty() or battle.sim.enemies.is_empty():
		return false
	if not battle.views.has(battle.sim.party[0].key) or not battle.views.has(battle.sim.enemies[0].key):
		return false
	var director: CameraDirector = battle._director
	return not director.is_blending() and battle.sim.current_actor() != null
