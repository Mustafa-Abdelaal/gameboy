extends GdUnitTestSuite
## The battle HUD text rules: nothing under the minimum font size (content/presentation/battle_hud.tres
## `min_font_size`), no label cut off or off screen with five enemies (content/encounters/five_enemies.tres),
## and the HUD wears the Saira theme.

const BATTLE_SCENE := "res://game/battle/battle.tscn"


var _old_window_size := Vector2i.ZERO


func after_test() -> void:
	RunSetup.fixed_encounter = &""
	if _old_window_size != Vector2i.ZERO:
		get_window().size = _old_window_size
		_old_window_size = Vector2i.ZERO


func _labels(node: Node, into: Array[Control]) -> void:
	for child in node.get_children():
		if child is Label or child is Button:
			into.append(child)
		_labels(child, into)


func test_every_font_size_in_the_hud_data_is_at_least_the_minimum() -> void:
	var presentation := Content.registry.presentation()
	var hud: HudConfig = presentation.hud
	assert_int(hud.min_font_size).is_greater_equal(18)
	for owner_config: Resource in [hud, presentation]:
		for info in owner_config.get_property_list():
			var prop: String = info["name"]
			if prop.ends_with("font_size") or prop.ends_with("font_size_small"):
				var value: int = owner_config.get(prop)
				assert_bool(value >= hud.min_font_size).override_failure_message(
						"%s = %d is under the minimum %d" % [prop, value, hud.min_font_size]).is_true()


func test_five_enemies_no_text_under_minimum_cut_off_or_off_screen() -> void:
	RunSetup.fixed_encounter = &"five_enemies"
	var window := get_window()
	_old_window_size = window.size
	window.size = Vector2i(1920, 1080)  # the test window is tiny; the HUD is laid out for 1920x1080
	await get_tree().process_frame
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	for i in 4:
		await get_tree().process_frame
	var hud_config: HudConfig = battle._hud
	assert_int(battle.sim.enemies.size()).is_equal(5)
	var screen := Rect2(Vector2.ZERO, Vector2(
			ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height")))
	var found: Array[Control] = []
	_labels(battle.get_node("HUD/Root"), found)
	var checked := 0
	for control in found:
		if not control.is_visible_in_tree():
			continue
		var text: String = control.text
		if text.is_empty():
			continue
		checked += 1
		var size_now := control.get_theme_font_size("font_size")
		assert_bool(size_now >= hud_config.min_font_size).override_failure_message(
				"'%s' is drawn at %d px (minimum %d)" % [text, size_now, hud_config.min_font_size]).is_true()
		var rect := control.get_global_rect()
		assert_bool(screen.encloses(rect)).override_failure_message(
				"'%s' is off screen at %s" % [text, rect]).is_true()
		if control is Label and (control as Label).clip_text:
			var font := control.get_theme_font("font")
			var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x
			assert_bool(wide <= rect.size.x + 1.0).override_failure_message(
					"'%s' is cut off: needs %d px, has %d" % [text, wide, rect.size.x]).is_true()
	assert_int(checked).is_greater(8)  # the cards and round buttons draw most of it


func test_the_hud_uses_the_saira_theme() -> void:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	var font := (battle.hud as Control).get_theme_default_font()
	assert_bool(font is FontVariation).is_true()
	assert_str((font as FontVariation).base_font.resource_path).contains("saira")
