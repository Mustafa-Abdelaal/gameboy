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


func test_no_hero_shows_the_face_through_the_hair_from_behind() -> void:
	for id in ["alice", "welt", "saber", "phainon"]:
		var view := _view("res://content/characters/%s.tres" % id)
		var close := _close_of(view)
		assert_array(close.through).is_not_empty()
		var camera := _camera(view, NEAR)
		close.update(camera)
		var front: float = close.through[0].get_instance_shader_parameter("through_fade")
		assert_float(front).override_failure_message("%s from in front" % id).is_greater(0.0)
		var head := view.head_position(Vector3(0, 1.5, 0))
		camera.look_at_from_position(head - view.head_forward() * NEAR, head)
		close.update(camera)
		for mesh in close.through:
			var behind: float = mesh.get_instance_shader_parameter("through_fade")
			assert_float(behind).override_failure_message("%s from behind" % id).is_equal(0.0)


func test_pale_brows_are_darkened_and_thickened_behind_the_fringe() -> void:
	var close := _close_of(_view("res://content/characters/alice.tres"))
	var entry := close.data.face_for(&"alice_default")
	var brow := close.model.find_child("Brow", true, false) as MeshInstance3D
	var first := (brow.get_surface_override_material(0) as ShaderMaterial).next_pass as ShaderMaterial
	assert_that(first.get_shader_parameter("tint")).is_equal(entry.through_tint)
	var higher := first.next_pass as ShaderMaterial
	assert_object(higher.shader).is_equal(FaceCloseUp.THROUGH_SHADER)
	assert_float(higher.get_shader_parameter("lift")).is_equal_approx(entry.through_thicken, 0.00001)
	var bad := entry.duplicate() as CloseUpFace
	bad.through_tint = Color.BLACK
	bad.through_thicken = -1.0
	assert_int(bad.validate().size()).is_equal(2)


func test_the_nose_patch_is_faded_for_welt_only() -> void:
	var view := _view("res://content/characters/welt.tres")
	var face := view.find_child("Face", true, false) as MeshInstance3D
	var material := face.get_active_material(0) as ShaderMaterial
	assert_float(material.get_shader_parameter("nose_strength")).is_less(1.0)
	# The faded area must sit on the painted patch: the face map is black there (always in shadow).
	var area := material.get_shader_parameter("nose_area") as Vector4
	var map := (material.get_shader_parameter("face_map") as Texture2D).get_image()
	map.decompress()
	var middle := Vector2(area.x + area.z, area.y + area.w) * 0.5 * Vector2(map.get_size())
	assert_float(map.get_pixelv(Vector2i(middle)).a).is_less(0.1)
	var other := _view("res://content/characters/saber.tres")
	var plain := (other.find_child("Face", true, false) as MeshInstance3D).get_active_material(0) as ShaderMaterial
	assert_that(plain.get_shader_parameter("nose_area")).is_equal(Vector4.ZERO)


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
