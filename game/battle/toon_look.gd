class_name ToonLook
extends RefCounted
## Builds and caches the toon ShaderMaterials for a ToonPreset (build item B15) and hands them to
## the meshes of a model. Presentation only. One material per preset surface, shared by every
## view that wears the same preset; per-fighter values (hit flash, tint) are instance uniforms.

const SHADER := preload("res://game/battle/toon_body.gdshader")
const FACE_SHADER := preload("res://game/battle/toon_face.gdshader")
## The visual layer toon meshes sit on (1-based, named in project.godot). The stage's rim light
## leaves this layer out of its cull mask so the shader's own rim is not doubled.
const TOON_LAYER := 2  # tune-ok

static var _cache: Dictionary = {}  # ToonPreset -> Array of ShaderMaterial (by surface index)


## The bit for TOON_LAYER in a layers or light_cull_mask value.
static func layer_mask() -> int:
	return 1 << (TOON_LAYER - 1)


static func clear_cache() -> void:
	_cache.clear()


## The material for surface `index` of `preset`, built once.
static func material_for(preset: ToonPreset, index: int) -> ShaderMaterial:
	if not _cache.has(preset):
		_cache[preset] = []
	var list: Array = _cache[preset]
	while list.size() <= index:
		list.append(null)
	if list[index] == null:
		list[index] = _build(preset, preset.surfaces[index])
	return list[index]


## Gives every mesh in `meshes` whose name matches a preset surface its toon material and the toon
## layer. Returns the meshes that were matched; the rest are left alone.
static func apply(meshes: Array, preset: ToonPreset) -> Array[MeshInstance3D]:
	var matched: Array[MeshInstance3D] = []
	if preset == null:
		return matched
	for node in meshes:
		var mesh := node as MeshInstance3D
		if mesh == null:
			continue
		for i in preset.surfaces.size():
			var surface := preset.surfaces[i]
			if surface != null and surface.mesh_name == String(mesh.name):
				mesh.material_override = null  # an override would hide the toon surface material
				mesh.set_surface_override_material(0, material_for(preset, i))
				mesh.layers = layer_mask()
				matched.append(mesh)
				break
	return matched


## The world-space forward and right of a head, from the skeleton, the head bone's index and the two
## axes in the bone's own space (B16). Returns [forward, right], unit length, no scale in them.
## The bone's current global pose is used, so call it after the skeleton advanced.
static func head_vectors(skeleton: Skeleton3D, bone: int, forward_axis: Vector3, right_axis: Vector3) -> Array[Vector3]:
	var basis := (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).basis.orthonormalized()
	return [(basis * forward_axis).normalized(), (basis * right_axis).normalized()]


static func _build(preset: ToonPreset, s: ToonSurface) -> ShaderMaterial:
	if s.kind == ToonSurface.Kind.FACE:
		return _build_face(preset, s)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("base_tex", s.base)
	m.set_shader_parameter("light_map", s.light_map)
	m.set_shader_parameter("ramp_warm", s.ramp_warm)
	m.set_shader_parameter("ramp_cool", s.ramp_cool)
	if s.has_second_set():
		m.set_shader_parameter("base_tex_2", s.base_2)
		m.set_shader_parameter("light_map_2", s.light_map_2)
	m.set_shader_parameter("has_second_set", s.has_second_set())
	m.set_shader_parameter("has_light_map", s.has_light_map())
	m.set_shader_parameter("single_material", s.kind == ToonSurface.Kind.HAIR)
	m.set_shader_parameter("use_vertex_ao", s.vertex_ao)
	m.set_shader_parameter("warm_amount", preset.warm_amount)
	m.set_shader_parameter("ramp_scale", preset.ramp_scale)
	m.set_shader_parameter("ramp_offset", preset.ramp_offset)
	m.set_shader_parameter("shadow_receive", preset.shadow_receive)
	m.set_shader_parameter("ambient_strength", preset.ambient_strength)
	m.set_shader_parameter("rim_width", preset.rim_width)
	m.set_shader_parameter("rim_softness", preset.rim_softness)
	m.set_shader_parameter("emission_threshold", preset.emission_threshold)
	m.set_shader_parameter("emission_tint", preset.emission_tint)
	m.set_shader_parameter("emission_strength", s.emission_strength)
	m.set_shader_parameter("bloom_boost", s.bloom_boost)
	m.set_shader_parameter("rim_strength", s.rim_strength)
	m.set_shader_parameter("spec_shininess", s.shininess_16())
	m.set_shader_parameter("spec_roughness", s.roughness_16())
	m.set_shader_parameter("spec_strength", s.strength_16())
	var colors := PackedVector4Array()
	for c in s.colors_16():
		colors.append(Vector4(c.r, c.g, c.b, c.a))
	m.set_shader_parameter("spec_color", colors)
	return m


static func _build_face(preset: ToonPreset, s: ToonSurface) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FACE_SHADER
	m.set_shader_parameter("base_tex", s.base)
	m.set_shader_parameter("face_map", s.face_map)
	m.set_shader_parameter("shadow_color", s.face_shadow_color)
	m.set_shader_parameter("softness", s.face_shadow_softness)
	m.set_shader_parameter("flip_u", s.face_map_flip_u)
	m.set_shader_parameter("shadow_receive", preset.shadow_receive)
	m.set_shader_parameter("ambient_strength", preset.ambient_strength)
	m.set_shader_parameter("rim_width", preset.rim_width)
	m.set_shader_parameter("rim_softness", preset.rim_softness)
	m.set_shader_parameter("emission_threshold", preset.emission_threshold)
	m.set_shader_parameter("emission_tint", preset.emission_tint)
	m.set_shader_parameter("emission_strength", s.emission_strength)
	m.set_shader_parameter("bloom_boost", s.bloom_boost)
	m.set_shader_parameter("rim_strength", s.rim_strength)
	return m


## Writes the stage's rim and ambient light into the shader's global uniforms (linear colours).
static func set_stage_globals(data: StageData) -> void:
	var rim := data.rim_color.srgb_to_linear()
	var energy := data.rim_energy
	var rot := Basis.from_euler(Vector3(deg_to_rad(data.rim_angle_degrees.x), deg_to_rad(data.rim_angle_degrees.y), 0.0))
	var amb := data.ambient_color.srgb_to_linear()
	RenderingServer.global_shader_parameter_set("toon_rim_color", Vector4(rim.r, rim.g, rim.b, energy))
	RenderingServer.global_shader_parameter_set("toon_rim_dir", rot.z)
	RenderingServer.global_shader_parameter_set("toon_ambient", Vector3(amb.r, amb.g, amb.b) * data.ambient_energy)
