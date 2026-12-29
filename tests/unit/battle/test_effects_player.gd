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


func _shielded(fx: EffectsPlayer, effect: ShieldEffect) -> MeshInstance3D:
	var holder := Node3D.new()
	add_child(holder)
	auto_free(holder)
	fx.status_applied(holder, "hero", effect)
	return holder.get_child(0) as MeshInstance3D if holder.get_child_count() > 0 else null


func test_a_shield_without_a_mark_keeps_the_shared_bubble() -> void:
	var fx := _player()
	var bubble := _shielded(fx, load("res://content/statuses/placeholder_shield.tres") as ShieldEffect)
	assert_object(bubble.mesh).is_instanceof(SphereMesh)
	assert_object((bubble.material_override as ShaderMaterial).shader).is_same(EffectsPlayer.BUBBLE_SHADER)


## Mash's shield shows a thin mark: no ball, it flares when it soaks a hit and goes with the shield.
func test_a_shield_with_a_mark_shows_flares_and_leaves() -> void:
	var fx := _player()
	var effect := load("res://content/statuses/mash_shield.tres") as ShieldEffect
	assert_object(effect.mark).is_not_null()
	var mark := _shielded(fx, effect)
	var mat := mark.material_override as ShaderMaterial
	assert_object(mark.mesh).is_instanceof(QuadMesh)
	assert_object(mat.shader).is_same(EffectsPlayer.SHIELD_MARK_SHADER)
	assert_vector(mark.position).is_equal(Vector3.UP * (fx._config.chest_height + effect.mark.lift))
	fx.shield_hit("somebody else")
	assert_float(float(mat.get_shader_parameter("flash"))).is_equal(0.0)
	fx.shield_hit("hero")
	assert_float(mat.get_shader_parameter("flash")).is_equal(effect.mark.flash)
	await get_tree().create_timer(effect.mark.flash_time + 0.1).timeout
	assert_float(mat.get_shader_parameter("flash")).is_equal_approx(0.0, 0.01)
	fx.status_removed("hero", effect)
	await get_tree().create_timer(0.3).timeout
	assert_bool(is_instance_valid(mark)).is_false()


## Mash's two shields look the same: a hero who has both shows one mark, and it stays until the last of them is gone.
func test_two_shields_with_the_same_mark_share_it() -> void:
	var fx := _player()
	var first := load("res://content/statuses/mash_shield.tres") as ShieldEffect
	var second := load("res://content/statuses/mash_guard_shield.tres") as ShieldEffect
	assert_object(second.mark).is_same(first.mark)
	var mark := _shielded(fx, first)
	var holder := mark.get_parent() as Node3D
	fx.status_applied(holder, "hero", second)
	assert_int(holder.get_child_count()).is_equal(1)
	assert_float((mark.material_override as ShaderMaterial).get_shader_parameter("flash")).is_equal(first.mark.flash)
	assert_object(_shielded(fx, second)).is_null()
	fx.status_removed("hero", first)
	await get_tree().create_timer(0.3).timeout
	assert_bool(is_instance_valid(mark)).is_true()
	fx.status_removed("hero", second)
	await get_tree().create_timer(0.3).timeout
	assert_bool(is_instance_valid(mark)).is_false()


## The hero falls with both shields on: their one mark is dropped once, not once per shield.
func test_a_shared_mark_is_dropped_once_when_all_auras_go() -> void:
	var fx := _player()
	var first := load("res://content/statuses/mash_shield.tres") as ShieldEffect
	var mark := _shielded(fx, first)
	fx.status_applied(mark.get_parent() as Node3D, "hero", load("res://content/statuses/mash_guard_shield.tres") as ShieldEffect)
	assert_int(fx._auras.size()).is_equal(2)
	assert_array(fx._auras_of("hero")).contains_exactly([mark])
	fx.clear_auras("hero")
	assert_int(fx._auras.size()).is_equal(0)
	await get_tree().create_timer(0.3).timeout
	assert_bool(is_instance_valid(mark)).is_false()
	fx.clear_auras("hero")  # nothing left: harmless
	fx.shield_hit("hero")
