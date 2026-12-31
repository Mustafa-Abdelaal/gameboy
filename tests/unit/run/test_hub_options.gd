extends GdUnitTestSuite
## The hub's Options button: keys reach it, and the volume can be changed in the middle of a run.

const HUB := "res://game/run_ui/team_hub.tscn"
const SAVE := "user://test_hub_options_tmp.cfg"
const OPTIONS := preload("res://game/main/options.gd")

var audio: AudioHub
var master := 1.0


func before_test() -> void:
	SaveStore.path_override = SAVE
	OPTIONS.last_tab = 0
	audio = AudioHub.get_hub(get_tree())
	master = audio.master_volume


func after_test() -> void:
	audio.master_volume = master
	audio.apply_volumes()
	OPTIONS.last_tab = 0
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.clear()


func _frames(count := 2) -> void:
	for i in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event)


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func test_keys_open_options_and_change_the_volume() -> void:
	RunSession.start(&"short")
	var hub: RunTeamHub = load(HUB).instantiate()
	add_child(hub)
	auto_free(hub)
	await _frames(4)
	var button := hub.find_child("OptionsButton", true, false) as Button
	var shop := hub.find_child("ShopButton", true, false) as Button
	shop.grab_focus()
	_key(KEY_RIGHT)
	_key(KEY_RIGHT)
	assert_object(_focused()).is_same(button)
	_key(KEY_ENTER)
	await _frames(4)
	assert_str(str(_focused().name)).is_equal("FullscreenCheck")
	_key(KEY_E)  # the sound tab
	await _frames()
	var before := audio.master_volume
	_key(KEY_LEFT if before > 0.5 else KEY_RIGHT)
	await _frames()
	assert_float(audio.master_volume).is_not_equal(before)
	_key(KEY_ESCAPE)
	await _frames(4)
	assert_object(_focused()).is_same(button)
	assert_object(RunSession.state).is_not_null()
