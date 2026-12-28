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
## The ink outline (B17). It is a second pass on each toon material, so it doubles the draw calls
## of every outlined character mesh (Welt: Body, Hair and Face, three more draws per fighter).
const OUTLINE_SHADER := preload("res://game/battle/toon_outline.gdshader")
## Positions closer than this (metres) count as the same point when smoothed normals are averaged.
const WELD_STEP := 0.0001  # tune-ok

static var _cache: Dictionary = {}  # [ToonPreset, SkinRecolour or null] -> Array of ShaderMaterial (by surface index)
static var _smooth_cache: Dictionary = {}  # source Mesh -> ArrayMesh with smoothed normals in TANGENT
## Set false (the screenshot tool's --outline=0) to build and apply toon materials without outlines.
static var outline_allowed := true


## The bit for TOON_LAYER in a layers or light_cull_mask value.
static func layer_mask() -> int:
	return 1 << (TOON_LAYER - 1)


static func clear_cache() -> void:
	_cache.clear()
	_smooth_cache.clear()


## The material for surface `index` of `preset` in the colours of `recolour`, built once.
static func material_for(preset: ToonPreset, index: int, recolour: SkinRecolour = null) -> ShaderMaterial:
	var look := [preset, recolour]
	if not _cache.has(look):
		_cache[look] = []
	var list: Array = _cache[look]
	while list.size() <= index:
		list.append(null)
	if list[index] == null:
		list[index] = _build(preset, preset.surfaces[index])
		if recolour != null:
			_paint(list[index], recolour.part_for(preset.surfaces[index].mesh_name, preset.surfaces[index].surface_index))
	return list[index]


## Puts the new colours of `part` on a freshly built material.
static func _paint(m: ShaderMaterial, part: RecolourPart) -> void:
	if part == null:
		return
	if part.base != null:
		m.set_shader_parameter("base_tex", part.base)
	if part.base_2 != null:
		m.set_shader_parameter("base_tex_2", part.base_2)
	if not part.dyes.is_empty():
		m.set_shader_parameter("dyed", true)
		m.set_shader_parameter("dye", part.dyes_16())


## Gives every mesh in `meshes` whose name matches a preset surface its toon materials and the toon
## layer. A material of the mesh with no entry (a see-through one, say) keeps its own look. Returns
## the meshes that were matched; the rest are left alone.
static func apply(meshes: Array, preset: ToonPreset, recolour: SkinRecolour = null) -> Array[MeshInstance3D]:
	var matched: Array[MeshInstance3D] = []
	if preset == null:
		return matched
	for node in meshes:
		var mesh := node as MeshInstance3D
		if mesh == null or preset.surface_for(String(mesh.name)) == null:
			continue
		mesh.material_override = null  # an override would hide the toon surface material
		mesh.layers = layer_mask()
		matched.append(mesh)
		if mesh.mesh == null:
			continue
		var entries: Array[int] = []
		var outlined := false
		for si in mesh.mesh.get_surface_count():
			var i := preset.index_for(String(mesh.name), si)
			entries.append(i)
			outlined = outlined or (i >= 0 and outline_on(preset, preset.surfaces[i]))
		if outlined:
			mesh.mesh = smoothed_mesh(mesh.mesh)
		for si in entries.size():
			if entries[si] >= 0:
				mesh.set_surface_override_material(si, material_for(preset, entries[si], recolour))
	return matched


## True when `surface` gets an ink outline under `preset`.
static func outline_on(preset: ToonPreset, surface: ToonSurface) -> bool:
	return outline_allowed and preset.outline_enabled and surface.outline_width > 0.0


## A copy of `source` whose TANGENT holds, per vertex, the normalised average of the normals of every
## vertex at the same position (so the outline hull does not tear at hard edges). Godot skins vertex,
## normal and tangent, so the hull follows the animation. Everything else is kept, face shapes (blend
## shapes) included. Built once per source mesh.
static func smoothed_mesh(source: Mesh) -> ArrayMesh:
	if _smooth_cache.has(source):
		return _smooth_cache[source]
	var copy := ArrayMesh.new()
	var with_shapes := source as ArrayMesh
	if with_shapes != null:  # the shapes must be declared before the first surface is added
		for b in with_shapes.get_blend_shape_count():
			copy.add_blend_shape(with_shapes.get_blend_shape_name(b))
		copy.blend_shape_mode = with_shapes.blend_shape_mode
	for si in source.get_surface_count():
		var arrays := source.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var shapes: Array[Array] = []
		if with_shapes != null:
			shapes = with_shapes.surface_get_blend_shape_arrays(si)
		if normals.size() == verts.size() and not verts.is_empty():
			var keys := _weld_keys(verts)
			arrays[Mesh.ARRAY_TANGENT] = _smoothed_tangents(keys, normals)
			for shape in shapes:  # a shape carries its own normals, so it needs its own tangents
				var shape_normals: PackedVector3Array = shape[Mesh.ARRAY_NORMAL]
				if shape_normals.size() == verts.size():
					shape[Mesh.ARRAY_TANGENT] = _smoothed_tangents(keys, shape_normals)
		var flags: int = source.surface_get_format(si) & ~((1 << Mesh.ARRAY_MAX) - 1)
		copy.add_surface_from_arrays(source.surface_get_primitive_type(si), arrays, shapes, {}, flags)
		copy.surface_set_material(si, source.surface_get_material(si))
	if source is ArrayMesh:
		copy.custom_aabb = (source as ArrayMesh).custom_aabb
	copy.resource_name = source.resource_name
	_smooth_cache[source] = copy
	return copy


## For every vertex, the number of the place it sits at (vertices at one position share it).
static func _weld_keys(verts: PackedVector3Array) -> PackedInt32Array:
	var keys := PackedInt32Array()
	keys.resize(verts.size())
	var ids := {}
	for i in verts.size():
		var v := verts[i]
		var k := Vector3i(roundi(v.x / WELD_STEP), roundi(v.y / WELD_STEP), roundi(v.z / WELD_STEP))
		if not ids.has(k):
			ids[k] = ids.size()
		keys[i] = ids[k]
	return keys


## Tangent array holding, per vertex, the average normal of every vertex at the same place.
static func _smoothed_tangents(keys: PackedInt32Array, normals: PackedVector3Array) -> PackedFloat32Array:
	var sums := {}
	for i in keys.size():
		sums[keys[i]] = (sums.get(keys[i], Vector3.ZERO) as Vector3) + normals[i]
	var tangents := PackedFloat32Array()
	tangents.resize(keys.size() * 4)  # tune-ok
	for i in keys.size():
		var n: Vector3 = (sums[keys[i]] as Vector3).normalized()
		if n == Vector3.ZERO:
			n = normals[i]
		tangents[i * 4] = n.x  # tune-ok
		tangents[i * 4 + 1] = n.y  # tune-ok
		tangents[i * 4 + 2] = n.z  # tune-ok
		tangents[i * 4 + 3] = 1.0  # tune-ok
	return tangents


## The world-space forward and right of a head, from the skeleton, the head bone's index and the two
## axes in the bone's own space (B16). Returns [forward, right], unit length, no scale in them.
## The bone's current global pose is used, so call it after the skeleton advanced.
static func head_vectors(skeleton: Skeleton3D, bone: int, forward_axis: Vector3, right_axis: Vector3) -> Array[Vector3]:
	var basis := (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).basis.orthonormalized()
	return [(basis * forward_axis).normalized(), (basis * right_axis).normalized()]


static func _build(preset: ToonPreset, s: ToonSurface) -> ShaderMaterial:
	var m := _build_shading(preset, s)
	if outline_on(preset, s):
		m.next_pass = _build_outline(preset, s)
	return m


static func _build_outline(preset: ToonPreset, s: ToonSurface) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = OUTLINE_SHADER
	o.set_shader_parameter("width_px", preset.outline_width_px * s.outline_width)
	o.set_shader_parameter("reference_height", preset.outline_reference_height)
	o.set_shader_parameter("ref_distance", preset.outline_ref_distance)
	o.set_shader_parameter("width_clamp", preset.outline_width_clamp)
	o.set_shader_parameter("z_push", preset.outline_z_push)
	o.set_shader_parameter("outline_color", s.outline_color)
	return o


static func _build_shading(preset: ToonPreset, s: ToonSurface) -> ShaderMaterial:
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
	m.set_shader_parameter("alpha_cut", s.alpha_cut)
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
	m.set_shader_parameter("edge_glow_width", preset.edge_glow_width)
	m.set_shader_parameter("edge_glow_strength", s.edge_glow_strength)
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
	var nose := s.face_nose_area
	m.set_shader_parameter("nose_area", Vector4(nose.position.x, nose.position.y, nose.end.x, nose.end.y))
	m.set_shader_parameter("nose_strength", s.face_nose_strength)
	m.set_shader_parameter("shadow_receive", preset.shadow_receive)
	m.set_shader_parameter("ambient_strength", preset.ambient_strength)
	m.set_shader_parameter("rim_width", preset.rim_width)
	m.set_shader_parameter("rim_softness", preset.rim_softness)
	m.set_shader_parameter("emission_threshold", preset.emission_threshold)
	m.set_shader_parameter("emission_tint", preset.emission_tint)
	m.set_shader_parameter("emission_strength", s.emission_strength)
	m.set_shader_parameter("bloom_boost", s.bloom_boost)
	m.set_shader_parameter("rim_strength", s.rim_strength)
	m.set_shader_parameter("glow_key", s.glow_key)
	m.set_shader_parameter("glow_key_range", s.glow_key_range)
	m.set_shader_parameter("glow_key_strength", s.glow_key_strength)
	return m


## The preset whose rim and ambient were last sent to the shader (tests read it: the headless renderer cannot give the values back).
static var last_globals: LightingPreset

## Writes a lighting preset's rim and ambient light into the shader's global uniforms (linear colours).
## Called by LightingDirector on every change, so a blend moves the characters together with the world.
static func set_light_globals(p: LightingPreset) -> void:
	last_globals = p
	var rim := p.rim_color.srgb_to_linear()
	var rot := Basis.from_euler(Vector3(deg_to_rad(p.rim_angle_degrees.x), deg_to_rad(p.rim_angle_degrees.y), 0.0))
	var amb := p.ambient_color.srgb_to_linear()
	RenderingServer.global_shader_parameter_set("toon_rim_color", Vector4(rim.r, rim.g, rim.b, p.rim_energy))
	RenderingServer.global_shader_parameter_set("toon_rim_dir", rot.z)
	RenderingServer.global_shader_parameter_set("toon_ambient", Vector3(amb.r, amb.g, amb.b) * p.ambient_energy)
