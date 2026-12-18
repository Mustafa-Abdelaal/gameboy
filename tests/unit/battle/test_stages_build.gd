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
