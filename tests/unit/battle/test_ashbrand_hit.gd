extends GdUnitTestSuite
## Kael Ashbrand's own basic-hit effect: his skin points at the style, the style at the scene, the scene
## at the look; the F10 panel lists the layers; and the battle-start warm-up draws it without a flicker.

const STYLE := "res://content/presentation/styles/ashbrand_cinder.tres"
const LOOK := "res://content/presentation/ashbrand_basic_hit_look.tres"
const SKIN := "res://content/skins/ashbrand_default.tres"
const LAYERS := [&"core", &"cut_hot", &"cut_glow", &"cut_echo", &"shock", &"sparks", &"embers"]
const BIG := 2.0  # metres: no warm-up flash may be this large on screen


func test_the_skin_uses_the_cinder_style_for_the_basic_attack() -> void:
	var skin := load(SKIN) as SkinData
	assert_object(skin.move_effect_styles.get(&"ashbrand_basic")).is_equal(load(STYLE))


func test_the_look_has_the_ember_layers_and_the_panel_lists_them() -> void:
	var style := load(STYLE) as EffectStyle
	var looks := EffectsTuning.looks_of(style)
	assert_int(looks.size()).is_equal(1)
	var names: Array = (looks[0] as SceneFxLook).layers.map(func(l: SceneFxLayer) -> StringName: return l.name)
	for layer_name in LAYERS:
		assert_array(names).contains([layer_name])
	assert_object(looks[0]).is_equal(load(LOOK))


func test_the_slash_layers_sweep_in_view_space_and_the_colours_are_in_the_palette() -> void:
	var look := load(LOOK) as SceneFxLook
	var slashes := 0
	for layer: SceneFxLayer in look.layers:
		if layer.shape == SceneFxLayer.Shape.SLASH:
			slashes += 1
			assert_bool(layer.offset_in_view).override_failure_message("%s is placed from the camera" % layer.name).is_true()
	assert_int(slashes).is_equal(3)
	var palette := look.palette
	for layer: SceneFxLayer in look.layers:
		if layer.palette_color != &"":
			assert_bool(palette.colors.has(layer.palette_color)).override_failure_message("%s: no such palette colour" % layer.name).is_true()


func test_the_warm_up_covers_every_layer_and_shows_nothing_big() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	auto_free(cam)
	cam.look_at_from_position(Vector3(-4, 2.5, 1), Vector3(3, 1, 0), Vector3.UP)
	var fx := EffectsPlayer.new()
	add_child(fx)
	auto_free(fx)
	fx.setup(cam, load("res://content/presentation/battle_presentation.tres") as BattlePresentationConfig)
	fx.warm_up([load(STYLE)])
	var scenes := fx.find_children("*", "SceneFx", true, false)
	assert_int(scenes.size()).override_failure_message("the hit scene is drawn once per hit").is_greater(0)
	for scene in scenes:
		assert_int((scene as SceneFx)._items.size()).override_failure_message("every layer is built").is_equal(LAYERS.size())
		for node in scene.find_children("*", "GeometryInstance3D", true, false):
			var size := 0.0
			if node is CPUParticles3D:
				size = (node as CPUParticles3D).mesh.get_aabb().get_longest_axis_size() * (node as CPUParticles3D).scale_amount_max
			elif node is MeshInstance3D:
				size = (node as MeshInstance3D).mesh.get_aabb().get_longest_axis_size() * (node as MeshInstance3D).global_basis.get_scale().x
			assert_float(size).override_failure_message("%s is %.3f m big during the warm-up" % [node, size]).is_less(BIG * 0.01)
