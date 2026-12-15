extends GdUnitTestSuite
## Two spawns of the same scene effect share one material and one mesh per layer (so the first hit
## compiles no new shader pipeline), and fading one spawn never touches the other.

const LOOK := "res://content/presentation/welt_basic_hit_look.tres"


func _spawn(look: SceneFxLook) -> SceneFx:
	var fx := SceneFx.new()
	fx.look = look
	add_child(fx)
	auto_free(fx)
	return fx


func _layer_node(fx: SceneFx, i: int) -> Node3D:
	return fx._items[i].node


func test_two_spawns_share_material_and_mesh_per_layer() -> void:
	var look := load(LOOK) as SceneFxLook
	var a := _spawn(look)
	var b := _spawn(look)
	assert_int(a._items.size()).is_greater(0)
	assert_int(b._items.size()).is_equal(a._items.size())
	for i in a._items.size():
		var na := _layer_node(a, i)
		var nb := _layer_node(b, i)
		if na is MeshInstance3D:
			assert_object((na as MeshInstance3D).material_override).is_same((nb as MeshInstance3D).material_override)
			assert_object((na as MeshInstance3D).mesh).is_same((nb as MeshInstance3D).mesh)
		else:
			assert_object((na as CPUParticles3D).material_override).is_same((nb as CPUParticles3D).material_override)


func test_fading_one_spawn_leaves_the_other_alone() -> void:
	var look := load(LOOK) as SceneFxLook
	var a := _spawn(look)
	var b := _spawn(look)
	var index := -1
	for i in a._items.size():
		if _layer_node(a, i) is MeshInstance3D:
			index = i
			break
	assert_int(index).is_greater_equal(0)
	var na := _layer_node(a, index) as MeshInstance3D
	var nb := _layer_node(b, index) as MeshInstance3D
	var mat := na.material_override as StandardMaterial3D
	var color_before := mat.albedo_color
	na.transparency = 0.8
	assert_float(nb.transparency).is_equal(0.0)
	assert_that(mat.albedo_color).is_equal(color_before)


func test_a_reloaded_look_gets_fresh_materials() -> void:
	var look := load(LOOK) as SceneFxLook
	var old := _spawn(look)
	var copy := look.duplicate(true) as SceneFxLook
	var fresh := _spawn(copy)
	var first_mesh := 0
	for i in old._items.size():
		if _layer_node(old, i) is MeshInstance3D:
			first_mesh = i
			break
	assert_object((_layer_node(old, first_mesh) as MeshInstance3D).material_override) \
		.is_not_same((_layer_node(fresh, first_mesh) as MeshInstance3D).material_override)
