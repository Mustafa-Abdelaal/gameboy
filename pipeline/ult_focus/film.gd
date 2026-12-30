extends SceneTree
## Films ultimates used out of turn in the golden battle (L15): one aimed, a second waiting behind it, a cancel,
## both played, one aimed and taken back on an enemy's turn, then (L26) one played before an enemy's attack and one
## called in the middle of an attack. Saves every frame as f_0000.jpg, a few stills as PNG, and prints the frame of
## each step. `--enemy-only` skips the first part. Start it so:
##   CAPTURE_RES=1280x720 tools/heavy.sh tools/capture_clip_script.sh pipeline/ult_focus/film.gd --out=/abs/folder

const FRAME_USEC := 33333
const LIMIT := 900  # frames to wait for anything before giving up

var _out := ""
var _frame := 0
var _next := 0
var _saving: Array[int] = []
var _battle: Node
var _enemy_only := false
var _seen := ""  # the last state line printed


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg == "--enemy-only":
			_enemy_only = true
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	seed(1)
	RunSetup.fixed_encounter = &"golden"
	change_scene_to_file("res://game/battle/battle.tscn")
	await scene_changed
	_battle = current_scene
	await _until(func() -> bool: return _battle._choosing, false)
	for unit in _battle.sim.enemies:  # nobody falls, so the film stays in one wave
		unit.max_hp = 1000000
		unit.hp = unit.max_hp
	_next = Time.get_ticks_usec()
	if not _enemy_only:
		await _out_of_turn()
	await _before_the_attack()
	await _during_the_attack()
	for task in _saving:
		WorkerThreadPool.wait_for_task_completion(task)
	print("ult film: ", _frame, " frames")
	quit()


func _out_of_turn() -> void:
	var others: Array = _battle.sim.party.filter(func(u: Variant) -> bool: return u != _battle.sim.current_actor())
	await _hold(40)
	_still("0_turn")
	_ult(others[0])
	await _hold(45)
	_still("1_focus")
	_ult(others[1])
	await _hold(45)
	_still("2_two_waiting")
	_battle._take_back()
	await _hold(45)
	_still("3_cancelled_first")
	_ult(others[0])
	await _hold(30)
	_battle._confirm_selected()
	await _until(func() -> bool: return _battle._aiming == others[0])
	await _hold(30)
	_battle._confirm_selected()
	await _until(func() -> bool: return _battle._choosing and _battle._ult_focus == null)
	await _hold(45)
	_still("4_returned")
	await _to_enemy_turn()
	_ult(others[2])
	await _until(func() -> bool: return _battle._aiming == others[2])
	await _hold(40)
	_still("5_on_enemy_turn")
	_battle._take_back()
	await _hold(20)
	_still("6_back_to_enemy")
	await _until(func() -> bool: return _battle._choosing)


## Pressed at the start of an enemy's turn, before it has attacked.
func _before_the_attack() -> void:
	await _to_enemy_turn()
	var hero = _battle.sim.party[1]
	_mark("A press (enemy's turn, no attack yet)")
	_ult(hero)
	await _hold(3)
	_mark("A pressed")
	await _until(func() -> bool: return _battle._aiming == hero)
	await _hold(30)
	_mark("A aiming")
	_battle._confirm_selected()
	await _until(func() -> bool: return _battle._ult != null)
	_mark("A ultimate starts")
	await _until(func() -> bool: return _battle._ult == null and _battle._ult_focus == null)
	_mark("A ultimate over")
	await _until(func() -> bool: return _battle._move_banner_up and not _battle._cur_source.is_party())
	_mark("A enemy attacks")
	await _until(func() -> bool: return _battle._choosing)
	await _hold(30)
	_mark("A end, a hero chooses")


## Pressed while the enemy's attack is on screen.
func _during_the_attack() -> void:
	await _to_enemy_turn()
	var hero = _battle.sim.party[2]
	_charge(hero)  # before the attack resolves, so its energy gains don't move the card back
	_mark("B enemy's turn")
	await _until(func() -> bool: return _battle._move_banner_up and not _battle._cur_source.is_party())
	_mark("B enemy attack starts")
	await _hold(8)
	_mark("B press (mid attack)")
	_battle._on_card_pressed(hero)
	await _hold(3)
	_mark("B pressed")
	await _until(func() -> bool: return _battle._aiming == hero)
	_mark("B attack over, aiming")
	await _hold(30)
	_battle._confirm_selected()
	await _until(func() -> bool: return _battle._ult != null)
	_mark("B ultimate starts")
	await _until(func() -> bool: return _battle._ult == null and _battle._ult_focus == null)
	_mark("B ultimate over")
	await _until(func() -> bool: return _battle._choosing)
	await _hold(45)
	_mark("B end, a hero chooses")


## Plays the heroes' turns until it is an enemy's turn and the screen says so.
func _to_enemy_turn() -> void:
	for i in 12:
		await _until(func() -> bool:
			var actor = _battle.sim.current_actor()
			return _battle._choosing or (not actor.is_party() and _battle._stage_actor == actor and _battle._ult == null))
		if not _battle._choosing:
			return
		_battle._confirm_selected()
	printerr("ult film: no enemy turn came")


func _charge(hero) -> void:
	hero.energy = hero.max_energy
	_battle.hud.set_card_energy(hero, hero.max_energy)


func _ult(hero) -> void:
	_charge(hero)
	_battle._on_card_pressed(hero)


func _mark(what: String) -> void:
	var hp: Array = _battle.sim.party.map(func(u: Variant) -> String: return "%s %d" % [u.display_name, u.hp])
	print("mark f=", _frame, " ", what, " | party ", ", ".join(hp))


## One line each time who has the turn, the view or the screen changes.
func _watch() -> void:
	if _battle == null or _battle.sim == null:
		return
	var actor = _battle.sim.current_actor()
	var seen := "turn=%s view=%s aim=%s ult=%s queued=%d choosing=%s banner=%s scale=%.2f" % [
		actor.display_name if actor != null else "-",
		_battle._ult_focus.display_name if _battle._ult_focus != null else "-",
		_battle._aiming.display_name if _battle._aiming != null else "-",
		_battle._ult.source.display_name if _battle._ult != null else "-",
		_battle.sim.action_queue.size(), _battle._choosing, _battle._move_banner_up, Engine.time_scale]
	if seen != _seen:
		_seen = seen
		print("state f=", _frame, " ", seen)


func _step(film := true) -> void:
	if film:
		_next = maxi(_next + FRAME_USEC, Time.get_ticks_usec())
	await process_frame
	await RenderingServer.frame_post_draw
	_watch()
	if film:
		var picture := root.get_texture().get_image()
		var path := _out.path_join("f_%04d.jpg" % _frame)
		_saving.append(WorkerThreadPool.add_task(func() -> void: picture.save_jpg(path, 0.9)))
		_frame += 1
		OS.delay_usec(maxi(_next - Time.get_ticks_usec(), 0))


func _hold(frames: int) -> void:
	for i in frames:
		await _step()


func _until(done: Callable, film := true) -> void:
	for i in LIMIT:
		if done.call():
			return
		await _step(film)
	printerr("ult film: gave up waiting at frame ", _frame)


func _still(name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))
