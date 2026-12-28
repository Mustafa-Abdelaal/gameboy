extends SceneTree
## Two stills of Jotaro's ultimate in the golden battle: while time stands still (grey) and after it runs on. Start it so:
##   CAPTURE_RES=1280x720 tools/heavy.sh tools/capture_clip_script.sh pipeline/jotaro_time_stop/stills.gd --out=/abs/folder
## No battle class may be named here as a type: this file is read before the global Content object exists.
## Nothing is drawn but the last frames before each picture, so it is quick on the processor too.

const LIMIT := 1500  # frames to wait for anything before giving up
const SECONDS := 1000  # real seconds before it gives up, inside the 1200 that tools/heavy.sh allows
const DRAWN := 4  # frames drawn before a picture; each is a 30th of a second in the battle

var _out := ""
var _battle: Node
var _dry := false  # --dry: no pictures, only the steps (for a quick run without drawing)


func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	for arg in OS.get_cmdline_user_args():
		_dry = _dry or arg == "--dry"
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	seed(1)
	RunSetup.fixed_encounter = &"golden"
	RunSetup.picked_squad = true
	for id in ["jotaro", "welt", "kiana", "archer"]:
		RunSetup.squad.append(load("res://content/characters/%s.tres" % id))
	_battle = load("res://game/battle/battle.tscn").instantiate()
	# The warm-up draws every effect of the game before the first turn: far too slow on the processor.
	_battle._warmup = load("res://game/battle/shader_warmup.gd").new()
	_battle.opening_enabled = false
	root.add_child(_battle)
	current_scene = _battle
	_say("battle loaded")
	if not await _until("the first turn", func() -> bool: return _battle._choosing):
		return
	for unit in _battle.sim.enemies:  # nobody falls, so the picture shows them standing
		unit.max_hp = 1000000
		unit.hp = unit.max_hp
	var hero = _battle.sim.party.filter(func(u: Variant) -> bool: return u.data.id == &"jotaro")[0]
	hero.energy = hero.max_energy
	_battle.hud.set_card_energy(hero, hero.max_energy)
	_battle._on_card_pressed(hero)
	if not await _until("aiming", func() -> bool: return _battle._aiming == hero):
		return
	_battle._confirm_selected()
	var stop = _battle._cues.world_stop
	if not await _until("a held hit", func() -> bool: return stop.is_on() and stop._grey == 1.0 and not stop._held.is_empty()):
		return
	await _picture("during", stop)
	if not await _until("time running on", func() -> bool: return not stop.is_on()):
		return
	await _picture("after_numbers", stop)
	if not await _until("the colour", func() -> bool: return stop._grey == 0.0):
		return
	await _picture("after", stop)
	quit()


func _picture(name: String, stop) -> void:
	if not _dry:
		RenderingServer.render_loop_enabled = true
		for i in DRAWN:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_out.path_join(name + ".png"))
		RenderingServer.render_loop_enabled = false
	_say(str("still ", name, ": time stopped ", stop.is_on(), ", grey ", stop._grey, ", waiting ", stop._held.size()))


## To the error stream, which is not lost when the run is stopped from outside.
func _say(text: String) -> void:
	printerr("stills: ", text, " (after ", Time.get_ticks_msec() / 1000, " s)")


func _until(what: String, done: Callable) -> bool:
	for i in LIMIT:
		if done.call():
			_say(what)
			return true
		if Time.get_ticks_msec() > SECONDS * 1000:
			break
		await process_frame
	_say("gave up waiting for " + what)
	quit(1)
	return false
