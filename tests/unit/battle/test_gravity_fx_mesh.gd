extends GdUnitTestSuite
## The imported-mesh layers of GravityFx (Mydei's crystals): the mesh is drawn as it is, the baked
## meshes carry what the crystal shaders read, and a layer without its mesh is reported.

const CRYSTALS := "res://assets/effects/mydei/crystals/"
const LOOKS := "res://content/presentation/mydei_ultimate_fx/"


func _layer(shape: GravityFxLayer.Shape, mesh: Mesh) -> GravityFxLayer:
	var layer := GravityFxLayer.new()
	layer.name = &"test"
	layer.shape = shape
	layer.mesh = mesh
	layer.count = 3
	layer.material = ShaderMaterial.new()
	layer.material.shader = load("res://game/battle/gravity_fx_shard.gdshader")
	return layer


func _nodes_of(layers: Array[GravityFxLayer]) -> Array:
	var fx := GravityFx.new()
	fx.look = GravityFxLook.new()
	fx.look.layers = layers
	add_child(fx)
	auto_free(fx)
	return fx.get_children()


func test_a_mesh_layer_draws_its_mesh_and_a_swarm_repeats_it() -> void:
	var box := BoxMesh.new()
	var nodes := _nodes_of([_layer(GravityFxLayer.Shape.MESH, box), _layer(GravityFxLayer.Shape.SPIKES, box), _layer(GravityFxLayer.Shape.CHUNKS, box)])
	assert_object((nodes[0] as MeshInstance3D).mesh).is_same(box)
	for i in [1, 2]:
		assert_object((nodes[i] as MultiMeshInstance3D).multimesh.mesh).is_same(box)
		assert_int((nodes[i] as MultiMeshInstance3D).multimesh.instance_count).is_equal(3)


## The warm-up draws every layer at once, standing still: a layer that starts later must not wait.
func test_a_warming_effect_shows_its_late_layers_at_once() -> void:
	for warming: bool in [true, false]:
		var late := _layer(GravityFxLayer.Shape.MESH, BoxMesh.new())
		late.delay = 5.0
		var fx := GravityFx.new()
		fx.look = GravityFxLook.new()
		fx.look.layers = [late] as Array[GravityFxLayer]
		fx.warming = warming
		add_child(fx)
		auto_free(fx)
		assert_bool((fx.get_child(0) as Node3D).visible).is_equal(warming)
		await get_tree().process_frame
		assert_bool((fx.get_child(0) as Node3D).visible).is_equal(warming)


func test_debris_without_a_mesh_keeps_the_plain_stone() -> void:
	var nodes := _nodes_of([_layer(GravityFxLayer.Shape.CHUNKS, null)])
	assert_object((nodes[0] as MultiMeshInstance3D).multimesh.mesh).is_not_null()


func test_a_mesh_layer_without_a_mesh_is_reported() -> void:
	for shape: GravityFxLayer.Shape in [GravityFxLayer.Shape.MESH, GravityFxLayer.Shape.SPIKES]:
		assert_array(_layer(shape, null).validate()).is_not_empty()
		assert_array(_layer(shape, BoxMesh.new()).validate()).is_empty()


func test_every_baked_crystal_carries_the_shader_data() -> void:
	var seen := 0
	for file in ResourceLoader.list_directory(CRYSTALS):
		var mesh := load(CRYSTALS + file) as ArrayMesh
		assert_object(mesh).override_failure_message(file).is_not_null()
		var arrays := mesh.surface_get_arrays(0)
		for part: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1]:
			assert_bool(arrays[part] != null).override_failure_message("%s part %d" % [file, part]).is_true()
		seen += 1
	assert_int(seen).is_greater(0)


func test_mydeis_looks_are_valid() -> void:
	for file in ResourceLoader.list_directory(LOOKS):
		assert_array((load(LOOKS + file) as GravityFxLook).validate()).override_failure_message(file).is_empty()
