extends RefCounted
## Does a shader compile? Works headless, where the engine still reads a shader's code to learn its settings
## (uniforms): a marker setting added at the end is listed only when the whole code compiled. The engine prints
## the line that is wrong itself ("SHADER ERROR"). Used by tools/check_scripts.gd and its test.

const MARKER := "zz_compiles_marker"


static func compiles(shader: Shader) -> bool:
	var relative := RegEx.create_from_string("#include\\s+\"(?!res://)")
	var copy := Shader.new()  # a copy has no folder of its own, so its includes get the whole path
	copy.code = relative.sub(shader.code, "#include \"%s/" % shader.resource_path.get_base_dir(), true) \
			+ "\nuniform float %s;\n" % MARKER
	return copy.get_shader_uniform_list().any(func(u: Dictionary) -> bool: return u.name == MARKER)
