extends GdUnitTestSuite
## The RING and SLASH shapes of a scene effect: they use the shared shader materials, take their
## colours from the look's palette, and the validator catches a palette name that is not there.

const LOOK := "res://content/presentation/welt_basic_hit_look.tres"


func _spawn(look: SceneFxLook) -> SceneFx:
	var fx := SceneFx.new()
	fx.look = look
	add_child(fx)
	auto_free(fx)
	return fx


func _layer_named(look: SceneFxLook, layer_name: StringName) -> SceneFxLayer:
	for l in look.layers:
		if l.name == layer_name:
			return l
	return null


func test_welt_hit_has_a_ring_and_slashes_that_use_shader_materials() -> void:
	var look := load(LOOK) as SceneFxLook
	var ring := _layer_named(look, &"ring")
	assert_object(ring).is_not_null()
	assert_int(ring.shape).is_equal(SceneFxLayer.Shape.RING)
	var fx := _spawn(look)
	var shaders := 0
	for it in fx._items:
		var node: Node3D = it.node
		if node is MeshInstance3D and (node as MeshInstance3D).material_override is ShaderMaterial:
			shaders += 1
	assert_int(shaders).is_greater_equal(2)


func test_ring_colours_come_from_the_palette_and_spawns_share_the_material() -> void:
	var look := load(LOOK) as SceneFxLook
	var ring := _layer_named(look, &"ring")
	var a := _spawn(look)
	var b := _spawn(look)
	var mat := ring.runtime_material as ShaderMaterial
	assert_object(mat).is_not_null()
	assert_that(mat.get_shader_parameter("color_start")).is_equal(look.palette.pick(ring.palette_color, Color.BLACK))
	assert_that(mat.get_shader_parameter("color_end")).is_equal(look.palette.pick(ring.end_palette_color, Color.BLACK))
	assert_int(a._items.size()).is_equal(b._items.size())


func test_missing_palette_name_is_a_problem() -> void:
	var look := (load(LOOK) as SceneFxLook).duplicate(true) as SceneFxLook
	assert_array(look.validate()).is_empty()
	_layer_named(look, &"ring").palette_color = &"no_such_colour"
	assert_array(look.validate()).is_not_empty()
