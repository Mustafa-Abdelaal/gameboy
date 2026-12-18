extends GdUnitTestSuite
## Floating numbers wear the Saira style of their kind, and a hit for 0 reads "Blocked".


func _pop(text: String, color: Color, pop := 1.4) -> Label:
	var fx: EffectsPlayer = auto_free(EffectsPlayer.new())
	add_child(fx)
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	fx.setup(camera, Content.registry.presentation())
	var label: Label = auto_free(Label.new())
	label.text = text
	label.add_theme_color_override("font_color", color)
	add_child(label)
	fx.animate_number(label, Vector2(100, 100), pop, 90.0, 1.1)
	return label


func test_each_kind_wears_its_own_style() -> void:
	var config := Content.registry.presentation()
	var look := config.vfx.number_look
	assert_object(_pop("120", config.damage_color).get_theme_font("font")).is_same(look.damage.font)
	assert_object(_pop("240!", config.crit_color, config.vfx.crit_number_pop).get_theme_font("font")).is_same(look.crit.font)
	assert_object(_pop("+30", config.heal_color, 1.0).get_theme_font("font")).is_same(look.heal.font)
	assert_object(_pop("Shield -9", config.shield_number_color, 1.0).get_theme_font("font")).is_same(look.shield.font)
	assert_object(_pop("7", config.dot_color, 1.0).get_theme_font("font")).is_same(look.dot.font)


func test_a_hit_for_nothing_reads_blocked() -> void:
	var config := Content.registry.presentation()
	var look := config.vfx.number_look
	for text: String in ["0", "0!"]:
		var label := _pop(text, config.damage_color)
		assert_str(label.text).is_equal(look.blocked_text)
		assert_bool(label.get_theme_color("font_color") == look.blocked_color).is_true()
	assert_str(_pop("10", config.damage_color).text).is_equal("10")
