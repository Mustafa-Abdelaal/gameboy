extends SceneTree
## Stills of the pause screen (one hero fallen), each Options tab and both questions, frames of pause opening
## and closing, and how loud the music is before, during and after pause. Start it like this:
##   tools/heavy.sh tools/capture_clip_script.sh tools/capture/pause_film.gd --out=/abs/folder
## `CAPTURE_RES=1280x720` in front films in that window size.

var _out := ""
var _frames := 0
var _record: AudioEffectCapture


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.substr(6)
	_run.call_deferred()


## A film that hit an error stops by itself, instead of waiting for the queue to end it.
func _process(_delta: float) -> bool:
	_frames += 1
	return _frames > 6000


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var store := load("res://game/run/save_store.gd")
	store.path_override = "user://pause_film_tmp.cfg"
	DirAccess.remove_absolute(store.path_override)
	change_scene_to_file("res://game/battle/battle.tscn")
	await scene_changed
	var battle := current_scene
	for i in 900:
		await process_frame
		if battle._choosing:
			break
	await _wait(1.0)
	# Loaded here, not named: the game's classes need its autoloads, which this script is compiled before.
	var hub = load("res://game/audio/audio_hub.gd").get_hub(self)
	hub.master_volume = 1.0
	hub.music_volume = 1.0
	hub.sfx_volume = 0.0  # only the music is measured
	hub.apply_volumes()
	_record = AudioEffectCapture.new()
	_record.buffer_length = 6.0
	AudioServer.add_bus_effect(0, _record)
	await _loudness("before")
	var fallen = battle.sim.party[2]
	var hp: int = fallen.hp
	fallen.hp = 0
	battle._open_pause()
	for i in 24:  # opening, every picture
		await _picture("open_%02d" % i)
	await _loudness("paused")
	await _picture("pause")
	battle._pause_menu._ask_give_up()
	await _wait(0.6)
	await _picture("question_give_up")
	battle._pause_menu.get_node("ChoiceBox").answer(-1)
	var box = load("res://game/ui/choice_box.gd").ask(battle._pause_menu, "Quit the game?", ["Cancel", "Quit"])
	await _wait(0.6)
	await _picture("question_quit")
	box.answer(-1)
	battle._pause_menu._on_options()
	await _wait(0.7)
	var options: Control = battle._pause_menu.get_child(battle._pause_menu.get_child_count() - 1)
	for i in 4:
		if i > 0:
			options.show_tab(i, 1)
			await _wait(0.5)
		await _picture("options_%d" % i)
	options.close()
	await _wait(0.6)
	fallen.hp = hp
	battle._close_pause()
	for i in 18:
		await _picture("close_%02d" % i)
	await _loudness("after")
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _picture(name: String) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":  # a dry run: errors and loudness, no pictures
		print("pause_film: would save %s, focus on %s, box %s" % [name, root.gui_get_focus_owner(), root.find_child("ChoiceBox", true, false)])
		return
	await RenderingServer.frame_post_draw
	if not name.begins_with("open_") and not name.begins_with("close_"):
		var box := root.find_child("ChoiceBox", true, false) as Control
		print("pause_film: saving %s at frame %d, box %s %s" % [name, _frames, box, box.is_visible_in_tree() if box != null else false])
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))


## The music's level over two real seconds (films run faster or slower than the clock the sound follows).
func _loudness(when: String) -> void:
	OS.delay_msec(100)
	_record.clear_buffer()
	var end := Time.get_ticks_msec() + 2000
	var sum := 0.0
	var count := 0
	while Time.get_ticks_msec() < end:
		await process_frame
		OS.delay_msec(10)
		for frame: Vector2 in _record.get_buffer(_record.get_frames_available()):
			sum += frame.length_squared() / 2.0
			count += 1
	print("pause_film: music %s %.1f dB (%d samples)" % [when, linear_to_db(maxf(sqrt(sum / maxi(count, 1)), 0.000001)), count])
