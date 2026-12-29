extends GdUnitTestSuite
## A shield's mark that comes with a wave (MarkArrival): there is only ever one shape on a hero, first the large line, then the lasting mark.

const SCENE := "res://assets/effects/mash/heavy/ward_outline.tscn"
const STEP := 0.05

var _hero: Node3D
var _attacker: Node3D


func before_test() -> void:
	_attacker = auto_free(Node3D.new())
	_hero = auto_free(Node3D.new())
	add_child(_attacker)
	add_child(_hero)


func _arrival(away: float) -> MarkArrival:
	_hero.position = Vector3(away, 0, 0)
	var fx: MarkArrival = (load(SCENE) as PackedScene).instantiate()
	fx.set_fighter(_attacker)
	fx.set_ally(_hero)
	add_child(fx)
	auto_free(fx)
	fx.set_process(false)  # the tests step its time by hand
	return fx


## A lasting mark as EffectsPlayer makes it, `size` = where its pop has got to.
func _mark(look: ShieldMarkLook, size := 1.0) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = EffectsPlayer.SHIELD_MARK_SHADER
	mat.set_shader_parameter("strength", look.strength)
	mark.material_override = mat
	mark.position = Vector3.UP * 1.3
	mark.scale = Vector3.ONE * size
	mark.set_meta(&"mark", look)
	return mark


func _settled(fx: MarkArrival) -> float:
	return (fx.material_override as ShaderMaterial).get_shader_parameter("settled")


func test_one_shape_from_the_wave_to_the_lasting_mark() -> void:
	var fx := _arrival(6.0)
	var whole := fx.draws + fx.stands + fx.settles
	var mark := _mark(fx.look, 1.5)
	_hero.add_child(mark)  # the status is faster than the wave
	assert_bool(mark.visible).is_false()
	fx._process(6.0 / fx.wave_speed - STEP)
	assert_bool(fx.visible).is_false()
	fx._process(STEP * 2.0)
	assert_bool(fx.visible).is_true()
	assert_float(_settled(fx)).is_equal(0.0)
	fx._process(whole)
	assert_float(_settled(fx)).is_equal(1.0)
	assert_vector(fx.global_position).is_equal_approx(mark.global_position, Vector3.ONE * 0.001)
	assert_bool(fx.visible and not mark.visible).is_true()  # the mark still shrinks to its size: it waits
	mark.scale = Vector3.ONE
	fx._process(STEP)
	assert_bool(mark.visible and not fx.visible).is_true()


func test_a_worn_mark_stays_until_the_wave_and_opens_up() -> void:
	var look := load("res://content/presentation/shield_marks/snowflake.tres") as ShieldMarkLook
	var mark := _mark(look)
	_hero.add_child(mark)
	var fx := _arrival(6.0)
	fx._process(STEP)
	assert_bool(mark.visible).is_true()
	fx._process(6.0 / fx.wave_speed - STEP)
	assert_bool(mark.visible).is_false()
	assert_float(_settled(fx)).is_equal_approx(1.0, 0.01)
	fx._process(fx.draws)
	assert_float(_settled(fx)).is_equal_approx(0.0, 0.01)


## Cut short (the battle restarts, the move is skipped): the lasting mark is seen at once.
func test_the_mark_comes_back_when_the_effect_is_taken_away() -> void:
	var fx := _arrival(0.0)
	var mark := _mark(fx.look)
	_hero.add_child(mark)
	fx._process(STEP)
	assert_bool(mark.visible).is_false()
	remove_child(fx)
	assert_bool(mark.visible).is_true()
