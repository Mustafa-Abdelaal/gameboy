extends GdUnitTestSuite
## Every stage file in content/stages/ builds through StageBuilder: a floor, a rim light and a sky.


func test_every_stage_builds_with_a_floor_and_sky() -> void:
	var dir := DirAccess.open("res://content/stages")
	assert_object(dir).is_not_null()
	var count := 0
	for file in dir.get_files():
		if not file.ends_with(".tres"):
			continue
		var stage := load("res://content/stages/" + file) as StageData
		assert_object(stage).override_failure_message(file).is_not_null()
		var root := Node3D.new()
		var env := WorldEnvironment.new()
		var sun := DirectionalLight3D.new()
		add_child(root)
		add_child(env)
		add_child(sun)
		auto_free(root)
		auto_free(env)
		auto_free(sun)
		StageBuilder.build(stage, root, env, sun)
		assert_object(root.get_node_or_null("Floor")).override_failure_message(file).is_not_null()
		assert_object(root.get_node_or_null("RimLight")).override_failure_message(file).is_not_null()
		assert_object(env.environment.sky).override_failure_message(file).is_not_null()
		count += 1
	assert_bool(count >= 7).is_true()


func test_no_ring_shape_reaches_into_the_battle_circle() -> void:
	var dir := DirAccess.open("res://content/stages")
	var checked := 0
	for file in dir.get_files():
		if not file.ends_with(".tres"):
			continue
		var stage := load("res://content/stages/" + file) as StageData
		for ring in stage.rings:
			for item in StageBuilder.ring_items(ring):
				assert_bool(item["reach"] >= stage.battle_radius).override_failure_message("%s: a ring shape reaches %s m, inside the battle circle (%s m)" % [file, item["reach"], stage.battle_radius]).is_true()
				checked += 1
	assert_bool(checked > 0).is_true()


## A small stage with a mesh floor, one mesh prop and one kind of strewn thing.
func _made_stage(prop_x: float, scatter_scale: float) -> StageData:
	var box := BoxMesh.new()
	box.size = Vector3(2, 1, 2)
	var stage := StageData.new()
	stage.id = &"made"
	stage.display_name = "Made"
	stage.lighting = LightingPreset.new()
	stage.lighting.id = &"made"
	stage.floor_mesh = PlaneMesh.new()
	stage.floor_material = StandardMaterial3D.new()
	stage.battle_radius = 10.0
	stage.clear_circles = [Vector3(10, 0, 5)]
	var prop := StageProp.new()
	prop.mesh = box
	prop.material = StandardMaterial3D.new()
	prop.position = Vector3(prop_x, 0, 0)
	prop.size = Vector3(2, 2, 2)
	stage.props = [prop]
	var scatter := StageScatter.new()
	scatter.mesh = box
	scatter.count = 30
	scatter.clumps = 4
	scatter.radius_min = 3.0
	scatter.radius_max = 12.0
	scatter.scale_min = scatter_scale
	scatter.scale_max = scatter_scale
	stage.scatter = [scatter]
	return stage


func _problems(stage: StageData) -> String:
	var found := PackedStringArray()
	for line in ContentValidator.validate([stage]):
		if "clear circle" in line or "scatter" in line:
			found.append(line)
	return "\n".join(found)


func test_a_mesh_stage_builds_its_ground_props_and_scatter() -> void:
	var stage := _made_stage(-20.0, 0.2)
	var root: Node3D = auto_free(Node3D.new())
	var env: WorldEnvironment = auto_free(WorldEnvironment.new())
	var sun: DirectionalLight3D = auto_free(DirectionalLight3D.new())
	for node: Node in [root, env, sun]:
		add_child(node)
	StageBuilder.build(stage, root, env, sun)
	var ground := root.get_node("Floor") as MeshInstance3D
	assert_object(ground.mesh).is_same(stage.floor_mesh)
	assert_object(ground.material_override).is_same(stage.floor_material)
	var props := root.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and n.name != &"Floor")
	assert_int(props.size()).is_equal(1)
	assert_vector((props[0] as Node3D).position).is_equal(Vector3(-20, 0, 0))
	assert_vector((props[0] as Node3D).scale).is_equal_approx(Vector3(2, 2, 2), Vector3.ONE * 0.001)
	var many := root.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D)
	assert_int(many.size()).is_equal(1)
	assert_int((many[0] as MultiMeshInstance3D).multimesh.instance_count).is_equal(30)


func test_scatter_stays_in_its_ring_and_repeats() -> void:
	var scatter := _made_stage(-20.0, 0.2).scatter[0]
	var items := StageBuilder.scatter_items(scatter)
	assert_array(items).is_equal(StageBuilder.scatter_items(scatter))
	for item in items:
		assert_float(Vector2(item.origin.x, item.origin.z).length()).is_between(2.999, 12.001)


func test_the_validator_keeps_the_fight_clear() -> void:
	assert_str(_problems(_made_stage(-20.0, 0.2))).is_empty()
	# 11.5 m out, but the box is 4 m wide: it reaches to 9.5 m.
	assert_str(_problems(_made_stage(-11.5, 0.2))).contains("inside the clear circle")
	# Outside the battle circle, inside the circle round the enemies.
	assert_str(_problems(_made_stage(16.0, 0.2))).contains("inside the clear circle")
	assert_str(_problems(_made_stage(-20.0, 1.0))).contains("scatter_low_height")


## Whoever is thrown lands on flat ground: the dirt arena's ground is at height 0 in every clear circle.
func test_the_dirt_ground_is_flat_where_bodies_land() -> void:
	var stage := load("res://content/stages/dirt_duel.tres") as StageData
	var checked := 0
	for at in (stage.floor_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		for circle: Vector3 in stage.clear_circles + [Vector3(0, 0, stage.battle_radius)]:
			if Vector2(at.x - circle.x, at.z - circle.y).length() <= circle.z:
				checked += 1
				assert_float(at.y).is_equal_approx(0.0, 0.001)
	assert_int(checked).is_greater(0)


## The made stage with one kind of motes, one light shaft and a passing sky.
func _living_stage() -> StageData:
	var stage := _made_stage(-20.0, 0.2)
	var motes := StageMotes.new()
	motes.count = 12
	motes.radius_min = 12.0
	motes.radius_max = 20.0
	motes.height_max = 5.0
	motes.size_min = 0.1
	motes.size_max = 0.2
	var shafts := StageShafts.new()
	shafts.spots = [Vector3(20, 0, 4)]
	shafts.length = 10.0
	shafts.near_fade = Vector2(1, 2)
	stage.ambience = StageAmbience.new()
	stage.ambience.motes = [motes]
	stage.ambience.shafts = shafts
	stage.ambience.sky_turn_degrees_per_second = 2.0
	return stage


func _build(stage: StageData) -> Dictionary:
	var root: Node3D = auto_free(Node3D.new())
	var env: WorldEnvironment = auto_free(WorldEnvironment.new())
	var sun: DirectionalLight3D = auto_free(DirectionalLight3D.new())
	for node: Node in [root, env, sun]:
		add_child(node)
	StageBuilder.build(stage, root, env, sun)
	return {"root": root, "env": env, "sun": sun}


func test_a_stage_without_ambience_gets_nothing_extra() -> void:
	var stage := _living_stage()
	var living: Node3D = _build(stage)["root"]
	stage.ambience = null
	var still: Node3D = _build(stage)["root"]
	assert_object(still.get_node_or_null("Ambience")).is_null()
	assert_int(still.get_child_count()).is_equal(living.get_child_count() - 1)


func test_ambience_is_drawn_behind_the_fight_and_hides_with_the_arena() -> void:
	var stage := _living_stage()
	var root: Node3D = _build(stage)["root"]
	var view := root.get_node("Ambience") as StageAmbienceView
	var drawn := view.find_children("*", "GeometryInstance3D", true, false)
	assert_int(drawn.size()).is_equal(2)
	assert_int((drawn[0] as MultiMeshInstance3D).multimesh.instance_count).is_equal(12)
	assert_int((drawn[1] as MultiMeshInstance3D).multimesh.instance_count).is_equal(1)
	for node: GeometryInstance3D in drawn:
		var material := node.material_override as ShaderMaterial
		assert_int(material.render_priority).is_less(0)
		assert_float(material.get_shader_parameter("clear_reach")).is_equal(15.0)  # the circle round the enemies: 10 + 5 m
	# What hides the arena in an ultimate (FxSchedulePlayer, StageSetPlayer) takes every GeometryInstance3D under the stage.
	for node in drawn:
		assert_bool(root.find_children("*", "GeometryInstance3D", true, false).has(node)).is_true()


func test_ambience_goes_dark_with_the_arena_and_comes_back() -> void:
	var stage := _living_stage()
	stage.lighting.sky_energy = 0.8
	var built := _build(stage)
	var lighting: LightingDirector = auto_free(LightingDirector.new())
	add_child(lighting)
	lighting.bind(built["env"], built["sun"], built["root"])
	lighting.set_base(stage.lighting)
	var view := (built["root"] as Node3D).get_node("Ambience") as StageAmbienceView
	var drawn := view.get_child(0) as MultiMeshInstance3D
	assert_float(view.level()).is_equal_approx(1.0, 0.001)
	lighting.blend_to(load("res://content/lighting/ultimate.tres"), 0.0)
	assert_float(view.level()).is_equal_approx(0.0, 0.001)
	view._process(1.0)
	assert_float((drawn.material_override as ShaderMaterial).get_shader_parameter("level")).is_equal_approx(0.0, 0.001)
	lighting.blend_back(0.0)
	view._process(1.0)
	assert_float((drawn.material_override as ShaderMaterial).get_shader_parameter("level")).is_equal_approx(1.0, 0.001)
	assert_float(view.sky_turn()).is_greater_equal(4.0)  # 2 s at 2 degrees


func test_the_validator_keeps_ambience_out_of_the_battle_circle() -> void:
	var stage := _living_stage()
	var found := func() -> String:
		return "\n".join(Array(ContentValidator.validate([stage])).filter(func(line: String) -> bool: return "ambience" in line))
	assert_str(found.call()).is_empty()
	stage.ambience.motes[0].sway = 3.0  # 12 m out, wandering 3 m: 9 m, inside the circle of 10
	assert_str(found.call()).contains("inside the battle circle")
	stage.ambience.motes[0].sway = 0.0
	stage.ambience.shafts.spots = [Vector3(11, 0, 4)]
	assert_str(found.call()).contains("ambience shaft at")
	stage.ambience.shafts = null
	stage.ambience.motes[0].count = ContentValidator.MAX_STAGE_MOTES + 1
	assert_str(found.call()).contains("more than")
