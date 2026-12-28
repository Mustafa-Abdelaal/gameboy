extends SceneTree
## Films ultimates used out of turn in the golden battle (L15): one aimed, a second waiting behind it, a cancel,
## both played, then one on an enemy's turn. Saves every frame as f_0000.jpg and a few stills as PNG. Start it so:
##   CAPTURE_RES=1280x720 tools/heavy.sh tools/capture_clip_script.sh pipeline/ult_focus/film.gd --out=/abs/folder

const FRAME_USEC := 33333
const LIMIT := 900  # frames to wait for anything before giving up

var _out := ""
var _frame := 0
var _next := 0
var _saving: Array[int] = []
var _battle: Node


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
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
	_battle._confirm_selected()  # the hero's own move, then an enemy's turn
	await _until(func() -> bool:
		var actor = _battle.sim.current_actor()
		return not actor.is_party() and _battle._stage_actor == actor)
	_ult(others[2])
	await _until(func() -> bool: return _battle._aiming == others[2])
	await _hold(40)
	_still("5_on_enemy_turn")
	_battle._take_back()
	await _hold(20)
	_still("6_back_to_enemy")
	await _hold(20)
	for task in _saving:
		WorkerThreadPool.wait_for_task_completion(task)
	print("ult film: ", _frame, " frames")
	quit()


func _ult(hero) -> void:
	hero.energy = hero.max_energy
	_battle.hud.set_card_energy(hero, hero.max_energy)
	_battle._on_card_pressed(hero)


func _step(film := true) -> void:
	if film:
		_next = maxi(_next + FRAME_USEC, Time.get_ticks_usec())
	await process_frame
	await RenderingServer.frame_post_draw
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
