extends GdUnitTestSuite
## Every battle effect builds and plays without errors, and cleans up after itself.


func _player() -> EffectsPlayer:
	var cam := Camera3D.new()
	add_child(cam)
	auto_free(cam)
	cam.look_at_from_position(Vector3(-4, 2.5, 1), Vector3(3, 1, 0), Vector3.UP)
	var fx := EffectsPlayer.new()
	add_child(fx)
	auto_free(fx)
	fx.setup(cam, load("res://content/presentation/battle_presentation.tres") as BattlePresentationConfig)
	return fx


func test_every_hit_style_plays_at_every_tier() -> void:
	var fx := _player()
	var dir := DirAccess.open("res://content/presentation/styles")
	for file in dir.get_files():
		if not file.ends_with(".tres"):
			continue
		var style := load("res://content/presentation/styles/" + file) as EffectStyle
		for weight in [EffectsPlayer.Weight.NORMAL, EffectsPlayer.Weight.HEAVY, EffectsPlayer.Weight.ULTIMATE]:
			for crit in [false, true]:
				fx.hit(style, Vector3(-2, 1, 0), Vector3(3, 1, 0), Vector3(3, 0, 0), weight, crit, 0.2)
	await get_tree().create_timer(0.3).timeout
	assert_object(fx).is_not_null()


func test_status_heal_defeat_and_numbers_play() -> void:
	var fx := _player()
	var holder := Node3D.new()
	add_child(holder)
	auto_free(holder)
	fx.add_blob_shadow(holder)
	fx.add_blob_shadow(holder)  # twice is fine
	assert_int(holder.get_child_count()).is_equal(1)
	fx.heal(Vector3.ZERO, Vector3.UP)
	fx.defeat(Vector3.ZERO, Vector3.UP, Color.RED)
	fx.camera_punch(0.05, Vector3.RIGHT)
	var label := Label.new()
	label.text = "123"
	add_child(label)
	var cfg := load("res://content/presentation/battle_presentation.tres") as BattlePresentationConfig
	fx.animate_number(label, Vector2(10, 10), cfg.vfx.crit_number_pop, 40.0, 0.1)
	await get_tree().create_timer(0.4).timeout
	assert_bool(is_instance_valid(label)).is_false()  # it freed itself


## The warm-up draws every effect once at battle start. The player must never see it: billboards and
## particles ignore the warm-up player's tiny scale, so their own meshes have to be tiny.
func test_nothing_the_warm_up_draws_is_big_enough_to_see() -> void:
	var fx := _player()
	var styles: Array = []
	for file in DirAccess.get_files_at("res://content/presentation/styles"):
		if file.ends_with(".tres"):
			styles.append(load("res://content/presentation/styles/" + file))
	fx.warm_up(styles)
	var checked := 0
	for node in fx.find_children("*", "GeometryInstance3D", true, false):
		var size := 0.0
		if node is CPUParticles3D:
			var p := node as CPUParticles3D
			size = p.mesh.get_aabb().get_longest_axis_size() * p.scale_amount_max
		elif node is MeshInstance3D:
			var mi := node as MeshInstance3D
			size = mi.mesh.get_aabb().get_longest_axis_size()
			var mat := mi.material_override as BaseMaterial3D
			if mat == null or mat.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED or mat.billboard_keep_scale:
				size *= mi.global_basis.get_scale().x
		checked += 1
		assert_float(size).override_failure_message("%s is %.3f m big during the warm-up" % [node, size]).is_less(0.02)
	assert_int(checked).is_greater(0)
	await get_tree().create_timer(0.3).timeout
