extends SceneTree
## Films a menu while it presses the keys for you, and saves single pictures on the way. Start it like this:
##   tools/heavy.sh tools/capture_clip_script.sh tools/capture/menu_film.gd --scene=res://game/gallery/gallery.tscn
##       --out=/abs/folder --keys=40:right,70:tab,100:escape --shots=60:alice,90:kit --frames=120
## `--keys=<frame>:<key name>` presses and releases that key (names as OS.find_keycode_from_string knows them).
## `--shots=<frame>:<name>` saves <name>.png. `--film=1` saves every frame as f_0000.jpg too (30 per second).
## `--mouse=<frame>:<x>x<y>` glides the pointer there (hover), `--click=<frame>:<x>x<y>` presses and releases it there:
##   places on the 1920x1080 picture, whatever the window size.
## `--pad=<frame>:<button>` presses a gamepad button: a b x y up down left right lb rb start back.
## `--squad=archer,saber,welt,mash` saves that squad first (`--back=alice` its back row; the replacement question needs one, and
##   only with it does a golden battle take the saved squad).
## `--fresh=1` uses an empty save of its own: no "Continue", and the owner's squad and choices stay as they are.
## `--timing=1` prints every frame whose work took longer than 0.05 s (a freeze); use it without --film.
## `--do=<frame>:<state>` forces a battle's state: win, lose, reward, replace; fall (the second hero is down);
## defeat (the squad falls, played as in the game: the moment before the panel and all).
## `--dev=0` films with developer mode off (only with --fresh).
## `CAPTURE_RES=1280x720` in front of the command films in that window size. Other `--name=value` words reach the game as usual.
## Frames last their real 1/30 s, so what loads in the background takes as long as in the game.

const FRAME_USEC := 33333
const HOLD_FRAMES := 3  # how long a click or a gamepad button stays down, so its pressed look can be seen
const DESIGN := Vector2(1920, 1080)
const PAD := {
	"a": JOY_BUTTON_A, "b": JOY_BUTTON_B, "x": JOY_BUTTON_X, "y": JOY_BUTTON_Y, "up": JOY_BUTTON_DPAD_UP,
	"down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
	"lb": JOY_BUTTON_LEFT_SHOULDER, "rb": JOY_BUTTON_RIGHT_SHOULDER, "start": JOY_BUTTON_START, "back": JOY_BUTTON_BACK,
}

var _args := {}
var _saving: Array[int] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.substr(arg.find("=") + 1)
	_run.call_deferred()


func _run() -> void:
	var out: String = _args.get("out", "user://")
	DirAccess.make_dir_recursive_absolute(out)
	var keys := _timed("keys")
	var shots := _timed("shots")
	var mouse := _timed("mouse")
	var clicks := _timed("click")
	var pad := _timed("pad")
	var states := _timed("do")
	if _args.has("fresh"):
		var store := load("res://game/run/save_store.gd")
		store.path_override = "user://menu_film_tmp.cfg"
		DirAccess.remove_absolute(store.path_override)
		if _args.get("dev", "") == "0":
			load("res://game/battle/animation_map_store.gd").set_developer_mode(false)
	if _args.has("squad"):
		load("res://game/run/save_store.gd").save_squad(PackedStringArray(String(_args["squad"]).split(",")),
				PackedStringArray(String(_args.get("back", "")).split(",", false)))
		# A golden battle brings its own squad; with a back row asked for, it takes the saved one.
		if _args.has("back"):
			load("res://game/run/run_setup.gd").picked_squad = true
	change_scene_to_file(_args["scene"])
	await scene_changed
	var film := _args.has("film")
	var next := Time.get_ticks_usec()
	for frame in int(_args.get("frames", "120")):
		for key: String in keys.get(frame, []):
			for pressed: bool in [true, false]:
				var event := InputEventKey.new()
				event.keycode = OS.find_keycode_from_string(key)
				event.physical_keycode = event.keycode
				event.pressed = pressed
				Input.parse_input_event(event)
		for place: String in mouse.get(frame, []):
			_move_mouse(place)
		for place: String in clicks.get(frame, []):
			_move_mouse(place)
			_click(place, true)
		for place: String in clicks.get(frame - HOLD_FRAMES, []):
			_click(place, false)
		for button: String in pad.get(frame, []):
			_pad_button(button, true)
		for button: String in pad.get(frame - HOLD_FRAMES, []):
			_pad_button(button, false)
		for state: String in states.get(frame, []):
			_force(state)
		next = maxi(next + FRAME_USEC, Time.get_ticks_usec())
		var began := Time.get_ticks_usec()
		await process_frame
		await RenderingServer.frame_post_draw
		var took := (Time.get_ticks_usec() - began) / 1e6
		if _args.has("timing") and took > 0.05:
			print("menu_film: frame ", frame, " took ", snappedf(took, 0.001), " s")
		if film or shots.has(frame):
			var picture := root.get_texture().get_image()
			for shot: String in shots.get(frame, []):
				picture.save_png(out.path_join(shot + ".png"))
				print("menu_film: saved ", shot, " ", picture.get_size())
			if film:
				_save_later(picture, out.path_join("f_%04d.jpg" % frame))
		OS.delay_usec(maxi(next - Time.get_ticks_usec(), 0))
	for task in _saving:
		WorkerThreadPool.wait_for_task_completion(task)
	quit()


func _place(place: String) -> Vector2:
	return Vector2(float(place.get_slice("x", 0)), float(place.get_slice("x", 1))) * Vector2(root.size) / DESIGN


## Two events: the first enters the control, the second counts as the hand really moving on it (UiFx.focus_on_hover).
func _move_mouse(place: String) -> void:
	for step: Vector2 in [Vector2(-2, -1), Vector2.ZERO]:
		var event := InputEventMouseMotion.new()
		event.position = _place(place) + step
		event.global_position = event.position
		event.relative = Vector2(2, 1)
		Input.parse_input_event(event)


func _click(place: String, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = _place(place)
	event.global_position = event.position
	event.pressed = pressed
	Input.parse_input_event(event)


func _pad_button(button: String, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = PAD[button]
	event.pressed = pressed
	Input.parse_input_event(event)


## Shows a battle's end, its reward or its replacement question without playing the fight up to there.
func _force(state: String) -> void:
	var battle := current_scene
	if state == "fall":
		battle.sim.party[1].hp = 0
		return
	if state == "defeat":
		for hero: RefCounted in battle.sim.party:
			hero.hp = 0
			battle.views[hero.key].play_defeat()
		battle.sim.outcome = BattleSim.Outcome.DEFEAT
		var ended := BattleEvent.new(BattleEvent.Type.BATTLE_ENDED)
		ended.outcome = BattleSim.Outcome.DEFEAT
		battle._choosing = false
		battle._play([ended] as Array[BattleEvent])
		return
	battle._generation += 1  # what is still playing stops
	battle._hide_replacement_prompt()  # an earlier forced question must not stay on top
	battle._reward_screen.visible = false
	match state:
		"win", "lose":
			var won := state == "win"
			battle.run.waves_cleared = 2 if won else 1
			battle.run.enemies_defeated = 6 if won else 3
			battle._tally.turns = 17
			battle._tally.total_damage = 48210
			var dealt := [21544, 14210, 8890, 3566]  # tune-ok: made-up damage for the picture
			for i in mini(battle.sim.party.size(), dealt.size()):
				if battle.sim.party[i].is_alive():
					battle._tally._by_hero[battle.sim.party[i]] = dealt[i]
			for enemy: RefCounted in battle.sim.enemies if won else []:
				battle.views[enemy.key].visible = false
			battle._show_fixed_fight_end(won)
		"reward":
			battle._show_rewards()
		"replace":
			if battle.sim.replacement_choices().is_empty():
				printerr("menu_film: replace needs a back row (--back=alice)")
			else:
				battle._show_replacement_prompt()


## Saves on another thread. The lambda holds the picture; `picture.save_jpg.bind()` would not, and it would be gone.
func _save_later(picture: Image, path: String) -> void:
	_saving.append(WorkerThreadPool.add_task(func() -> void: picture.save_jpg(path, 0.9)))


## "40:right,70:tab" as {40: ["right"], 70: ["tab"]}.
func _timed(arg: String) -> Dictionary:
	var found := {}
	for word: String in String(_args.get(arg, "")).split(",", false):
		var at := int(word.get_slice(":", 0))
		found[at] = found.get(at, []) + [word.get_slice(":", 1)]
	return found
