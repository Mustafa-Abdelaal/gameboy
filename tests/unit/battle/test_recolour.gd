extends GdUnitTestSuite
## A recolour (SkinData.recolour) paints other colours on the toon materials of the same model, and leaves the
## materials of the look it is based on alone. No look tests: the owner judges those.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const MYDEI := preload("res://content/characters/mydei.tres")


func _part(mesh_name: String, dyes: Dictionary, base: Texture2D = null) -> RecolourPart:
	var part := RecolourPart.new()
	part.mesh_name = mesh_name
	part.dyes = dyes
	part.base = base
	return part


func _recoloured(parts: Array) -> SkinData:
	var skin := SkinData.new()
	skin.id = &"mydei_test"
	skin.base = MYDEI.default_skin
	skin.recolour = SkinRecolour.new()
	skin.recolour.parts.assign(parts)
	return skin


func _body(skin: SkinData) -> ShaderMaterial:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	auto_free(view)
	var unit := Combatant.from_character(MYDEI, 0)
	unit.skin = skin
	view.setup(unit, load(CONFIG_PATH) as BattlePresentationConfig)
	var mesh := view._model.find_children("Body", "MeshInstance3D", true, false)[0] as MeshInstance3D
	return mesh.get_surface_override_material(0) as ShaderMaterial


func test_the_model_gets_the_dye_and_the_base_look_keeps_its_material() -> void:
	var skin := _recoloured([_part("Body", {2: Color(0, 0, 1, 0.5)})])
	var dyed := _body(skin)
	var plain := _body(MYDEI.default_skin)
	assert_bool(dyed.get_shader_parameter("dyed")).is_true()
	assert_vector(dyed.get_shader_parameter("dye")[2]).is_equal(Vector4(0, 0, 1, 0.5))
	assert_float(dyed.get_shader_parameter("dye")[3].w).is_equal(0.0)
	assert_object(dyed).is_not_same(plain)
	assert_object(plain.get_shader_parameter("dyed")).is_null()
	assert_object(dyed.get_shader_parameter("base_tex")).is_same(plain.get_shader_parameter("base_tex"))


func test_two_units_in_the_same_recolour_share_one_material() -> void:
	var skin := _recoloured([_part("Body", {0: Color.BLUE})])
	assert_object(_body(skin)).is_same(_body(skin))


func test_another_picture_replaces_the_bases() -> void:
	var picture := PlaceholderTexture2D.new()
	var mat := _body(_recoloured([_part("Body", {}, picture)]))
	assert_object(mat.get_shader_parameter("base_tex")).is_same(picture)
	assert_object(mat.get_shader_parameter("dyed")).is_null()


func test_the_validator_finds_what_would_do_nothing() -> void:
	var preset := MYDEI.default_skin.toon_preset
	var text := func(parts: Array) -> String: return "\n".join(_recoloured(parts).recolour.problems(preset))
	assert_str(text.call([_part("Body", {0: Color.BLUE}), _part("Hair", {0: Color.RED})])).is_empty()
	assert_str(text.call([])).contains("no parts")
	assert_str(text.call([_part("Boddy", {0: Color.BLUE})])).contains("no material -1 on a mesh 'Boddy'")
	assert_str(text.call([_part("Body", {})])).contains("changes nothing")
	assert_str(text.call([_part("Body", {8: Color.BLUE})])).contains("second texture set")
	assert_str(text.call([_part("Body", {99: Color.BLUE})])).contains("not an area number")
	assert_str(text.call([_part("Body", {0: Color(0, 0, 1, 0)})])).contains("strength")
	assert_str(text.call([_part("Hair", {1: Color.BLUE})])).contains("only area 0")
	assert_str(text.call([_part("Face", {0: Color.BLUE})])).contains("cannot be dyed")
	assert_str(text.call([_part("Body", {0: Color.BLUE}), _part("Body", {1: Color.BLUE})])).contains("two parts")
	assert_str("\n".join(_recoloured([_part("Body", {0: Color.BLUE})]).recolour.problems(null))).contains("no toon_preset")
