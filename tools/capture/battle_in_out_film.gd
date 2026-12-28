extends SceneTree
## Films the way into a battle and out of it: team select, the start press, the fight's opening, then the
## result panel after a win and after a loss. Before filming it starts two battles without saving pictures and
## writes to <out>/times.txt how long the start press took to reach the first turn.
## Run: tools/heavy.sh tools/capture_clip_script.sh tools/capture/battle_in_out_film.gd --out=/abs/dir [--no-film]
## One JPG a frame: a_ = into the battle, v_ = victory, d_ = defeat (a key is pressed at its frame 8).

const TEAM := ["archer", "saber", "welt", "mash"]
const FRAME_MS := 1000.0 / 30.0
var out := ""
var film := true
var log_file: FileAccess


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		film = film and arg != "--no-film"
	DirAccess.make_dir_recursive_absolute(out)
	log_file = FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	load("res://game/run/save_store.gd").save_squad(PackedStringArray(TEAM))
	_run.call_deferred()


func _run() -> void:
	await _enter("first battle, Enter mashed", true, false)
	await _enter("second battle, Enter mashed", true, false)
	await _enter("third battle, nothing pressed", false, film)
	if film:
		await _frames(20)
		await _result(true, "v", -1)
		await _result(false, "d", 8)
	log_file.close()
	quit()


## Opens team select, presses the start button and waits for the first turn.
## `real` adds up what a player would wait: a frame lasts as long as its work, at least a thirtieth.
func _enter(what: String, mash: bool, save: bool) -> void:
	change_scene_to_file("res://game/main/team_select.tscn")
	await _frames(75)
	(current_scene.get_node("%StartButton") as Button).grab_focus()
	await _frames(5)
	var at := 0
	if save:
		for i in 12:
			await process_frame
			await _shot("a", at)
			at += 1
	var start := Time.get_ticks_msec()
	var last := start
	var real := 0.0
	var frames := 0
	var arrived := -1.0
	var slow := PackedStringArray()
	_key(KEY_ENTER, true)
	while true:
		await process_frame
		if frames == 1:
			_key(KEY_ENTER, false)
		OS.delay_msec(maxi(0, int(FRAME_MS) - (Time.get_ticks_msec() - last)))  # work in the background gets a real frame
		var now := Time.get_ticks_msec()
		real += maxf(now - last, FRAME_MS)
		if now - last > 60:
			slow.append("%d:%d" % [frames, now - last])
		last = now
		frames += 1
		var battle := current_scene
		var there := battle != null and battle.scene_file_path.ends_with("battle.tscn")
		if there and arrived < 0.0:
			arrived = real
		if there and battle._choosing:
			break
		if mash and frames > 3:
			_key(KEY_ENTER, frames % 4 == 0)
		if save:
			await _shot("a", at)
			at += 1
			last = Time.get_ticks_msec()
	_key(KEY_ENTER, false)
	log_file.store_line("%s: battle scene after %d ms, first turn after %d ms (%d frames, work alone %d ms); slow frames %s" % [
			what, arrived, real, frames, Time.get_ticks_msec() - start, ", ".join(slow)])
	log_file.flush()


func _result(won: bool, letter: String, key_at: int) -> void:
	var battle := current_scene
	battle._end_screen.close()
	battle._generation += 1  # what is still playing stops
	battle.run.waves_cleared = 2 if won else 1
	battle.run.enemies_defeated = 6 if won else 3
	battle._tally.turns = 17
	battle._tally.total_damage = 48210
	battle._tally._by_hero[battle.sim.party[0]] = 21544
	if won:
		for enemy: RefCounted in battle.sim.enemies:
			battle.views[enemy.key].visible = false
	battle._show_fixed_fight_end(won)
	for i in 60:
		if i == key_at:
			_key(KEY_ENTER, true)
		elif i == key_at + 2:
			_key(KEY_ENTER, false)
		elif i == 40:
			_key(KEY_DOWN, true)
		elif i == 42:
			_key(KEY_DOWN, false)
		await process_frame
		await _shot(letter, i)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _shot(letter: String, at: int) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [out, letter, at], 0.92)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
