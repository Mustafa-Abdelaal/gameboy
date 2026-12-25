extends GdUnitTestSuite
## The close-up look (FaceCloseUp): the face's own light switches on a camera cut only and stays as it is
## otherwise, a hit-stop changes nothing, and the brows show through the fringe.

const VIEW := preload("res://game/battle/combatant_view.tscn")
const CONFIG := "res://content/presentation/battle_presentation.tres"
const NEAR := 1.2
const FAR := 8.0


func _view(path: String) -> CombatantView:
	var view := VIEW.instantiate() as CombatantView
	view.auto_tick = false
	add_child(auto_free(view))
	view.setup(Combatant.from_character(load(path) as CharacterData, 0), load(CONFIG) as BattlePresentationConfig)
	view.tick(0.0)
	return view


func _close_of(view: CombatantView) -> FaceCloseUp:
	return view.find_child("FaceCloseUp", true, false) as FaceCloseUp


func _camera(view: CombatantView, metres: float) -> Camera3D:
	var camera := auto_free(Camera3D.new()) as Camera3D
	add_child(camera)
	camera.fov = 30.0
	var head := view.head_position(Vector3(0, 1.5, 0))
	camera.look_at_from_position(head + view.head_forward() * metres, head)
	camera.make_current()
	return camera


func _light(close: FaceCloseUp) -> Vector4:
	var value: Variant = close.faces[0].get_instance_shader_parameter("face_light")
	return Vector4.ZERO if value == null else value


func test_data_is_valid() -> void:
	var config := load(CONFIG) as BattlePresentationConfig
	assert_object(config.close_up).is_not_null()
	assert_array(Array(config.close_up.validate())).is_empty()


func test_light_switches_on_a_cut_only() -> void:
	var view := _view("res://content/characters/welt.tres")
	var close := _close_of(view)
	assert_object(close).is_not_null()
	var camera := _camera(view, FAR)
	close.update(camera)
	assert_bool(close.on).is_false()
	assert_float(_light(close).w).is_equal(0.0)
	# The camera creeps in, step by step: the face gets big, but nothing was cut.
	var head := view.head_position(Vector3(0, 1.5, 0))
	var away := camera.global_position - head
	var steps := 40
	for i in steps:
		camera.global_position = head + away * lerpf(1.0, NEAR / FAR, float(i + 1) / steps)
		close.update(camera)
	assert_float(close.share(camera, head)).is_greater(close.data.face_share)
	assert_bool(close.on).is_false()
	# A cut to the close-up switches it on; creeping back out keeps it; a cut away ends it.
	close.update(_camera(view, NEAR))
	assert_bool(close.on).is_true()
	assert_float(_light(close).w).is_equal(1.0)
	var near := get_viewport().get_camera_3d()
	near.global_position += near.global_basis.z * close.data.cut_metres * 0.5
	close.update(near)
	assert_bool(close.on).is_true()
	close.update(_camera(view, FAR))
	assert_bool(close.on).is_false()
	assert_float(_light(close).w).is_equal(0.0)


func test_hit_stop_changes_nothing() -> void:
	var view := _view("res://content/characters/welt.tres")
	var close := _close_of(view)
	var camera := _camera(view, NEAR)
	close.update(camera)
	var before := _light(close)
	view.freeze_body(0.5)
	view.tick(0.1)
	close.update(camera)
	assert_bool(close.on).is_true()
	assert_bool(_light(close).is_equal_approx(before)).is_true()


func test_brows_show_through_the_fringe() -> void:
	for path in ["res://content/characters/welt.tres", "res://content/characters/alice.tres"]:
		var close := _close_of(_view(path))
		assert_object(close).is_not_null()
		assert_array(close.through).is_not_empty()
		for mesh in close.through:
			var material := mesh.get_surface_override_material(0) as ShaderMaterial
			assert_object((material.next_pass as ShaderMaterial).shader).is_equal(FaceCloseUp.THROUGH_SHADER)
		var fringe := close.model.find_child("Hair" if "welt" in path else "Bang", true, false) as MeshInstance3D
		var hair := fringe.get_active_material(0) as ShaderMaterial
		assert_str(hair.shader.code).contains(FaceCloseUp.FRINGE_LINE)
	# In front it is full, from behind it is gone.
	var close := _close_of(_view("res://content/characters/welt.tres"))
	assert_float(close.through_fade(Vector3.BACK, Vector3.BACK, Vector3.UP)).is_equal_approx(close.data.through_strength, 0.001)
	assert_float(close.through_fade(Vector3.FORWARD, Vector3.BACK, Vector3.UP)).is_equal(0.0)


func test_hero_without_face_data_gets_nothing() -> void:
	var view := _view("res://content/characters/kiana.tres")
	assert_object(_close_of(view)).is_null()


func test_the_face_light_copies_the_key_light_not_a_lamp_that_skips_the_heroes() -> void:
	var stage := auto_free(Node3D.new()) as Node3D
	add_child(stage)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.0
	stage.add_child(key)
	var rim := DirectionalLight3D.new()  # stronger, but it never lights a hero's neck
	rim.light_energy = 3.0
	rim.light_cull_mask = 0xFFFFFFFF ^ ToonLook.layer_mask()
	stage.add_child(rim)
	assert_object(FaceCloseUp._brightest(stage)).is_same(key)
