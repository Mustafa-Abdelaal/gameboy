extends GdUnitTestSuite
## Options writes each change as it is made: closing the game's window with Options open loses nothing.

const OPTIONS_SCENE := "res://game/main/options.tscn"
const SCRIPT := preload("res://game/main/options.gd")
const SAVE := "user://test_options_save_tmp.cfg"

var audio: AudioHub
var master := 1.0


func before_test() -> void:
	SaveStore.path_override = SAVE
	DirAccess.remove_absolute(SAVE)
	SCRIPT.last_tab = 0
	audio = AudioHub.get_hub(get_tree())
	master = audio.master_volume


func after_test() -> void:
	audio.master_volume = master
	audio.apply_volumes()
	SCRIPT.last_tab = 0
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""


func _open() -> Control:
	var options: Control = auto_free(load(OPTIONS_SCENE).instantiate())
	add_child(options)
	return options


func test_volume_is_saved_without_closing() -> void:
	var slider := _open().find_child("MasterSlider", true, false) as HSlider
	slider.value = 0.25 if slider.value > 0.5 else 0.75
	assert_float(SaveStore.load_audio()["master"]).is_equal_approx(slider.value, 0.001)


func test_window_size_and_full_screen_are_saved_without_closing() -> void:
	var options := _open()
	var sizes := options.get_node("%SizeOption") as OptionButton
	sizes.item_selected.emit(0)
	var picked: Vector2i = sizes.get_item_metadata(0)
	assert_int(SaveStore.load_settings()["window_width"]).is_equal(picked.x)
	var full := options.find_child("FullscreenCheck", true, false) as CheckBox
	full.toggled.emit(true)
	assert_bool(SaveStore.load_settings()["fullscreen"]).is_true()
	full.toggled.emit(false)
	assert_bool(SaveStore.load_settings()["fullscreen"]).is_false()
