extends GdUnitTestSuite
## The check that a shader compiles (tools/shader_check.gd, run over the whole game by tools/check_scripts.gd).

const ShaderCheck := preload("res://tools/shader_check.gd")


func _shader(code: String) -> Shader:
	var shader := Shader.new()
	shader.code = code
	return shader


func test_a_sound_shader_passes() -> void:
	assert_bool(ShaderCheck.compiles(_shader("shader_type spatial;\nvoid fragment() { ALBEDO = vec3(1.0); }\n"))).is_true()


## Its includes are written without a folder, so this also shows that those are still found.
func test_a_shader_with_an_include_beside_it_passes() -> void:
	assert_bool(ShaderCheck.compiles(load("res://assets/props/madara_susanoo/susanoo_body.gdshader"))).is_true()


func test_a_broken_shader_is_caught() -> void:
	var printing := Engine.print_error_messages
	Engine.print_error_messages = false  # the engine's own report of the broken line, which verify.sh would fail on
	var compiled := ShaderCheck.compiles(_shader("shader_type spatial;\nvoid fragment() { ALBEDO = vec3(not_a_thing); }\n"))
	Engine.print_error_messages = printing
	assert_bool(compiled).is_false()
