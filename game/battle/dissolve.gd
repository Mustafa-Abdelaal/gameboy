class_name Dissolve
extends RefCounted
## Makes a set of meshes dissolve, and puts them back solid. Toon materials (and their outline pass)
## already carry dissolve.gdshaderinc; any other material is swapped for dissolve_plain.gdshader
## until restore(). The amount is per mesh, so fighters sharing a material are not touched.

const PLAIN_SHADER := preload("res://game/battle/dissolve_plain.gdshader")
const PARAM := &"dissolve"
## The alpha below which a see-through part of a swapped material is cut away.
const ALPHA_CUT := 0.5  # tune-ok

var _saved: Array[Dictionary] = []  # per mesh: what restore() puts back


## Readies `meshes` at amount 0. A second call starts over.
func begin(meshes: Array[MeshInstance3D], edge_color: Color, edge_width: float, cell: float) -> void:
	restore()
	for mesh in meshes:
		var surfaces: Array[Material] = []
		var count := mesh.mesh.get_surface_count() if mesh.mesh != null else 0
		for i in count:
			surfaces.append(mesh.get_surface_override_material(i))
		_saved.append({"mesh": mesh, "override": mesh.material_override, "overlay": mesh.material_overlay, "surfaces": surfaces})
		mesh.material_overlay = null  # it would still paint the holes
		if mesh.material_override != null:
			mesh.material_override = _ready_material(mesh.material_override, edge_color, edge_width, cell)
		else:
			for i in count:
				mesh.set_surface_override_material(i, _ready_material(mesh.get_active_material(i), edge_color, edge_width, cell))


## 0 solid .. 1 gone.
func set_amount(amount: float) -> void:
	for entry in _saved:
		if is_instance_valid(entry.mesh):
			(entry.mesh as MeshInstance3D).set_instance_shader_parameter(PARAM, amount)


func restore() -> void:
	set_amount(0.0)
	for entry in _saved:
		if not is_instance_valid(entry.mesh):
			continue
		var mesh := entry.mesh as MeshInstance3D
		mesh.material_override = entry.override
		mesh.material_overlay = entry.overlay
		var surfaces: Array[Material] = entry.surfaces
		for i in surfaces.size():
			mesh.set_surface_override_material(i, surfaces[i])
	_saved.clear()


static func _ready_material(material: Material, edge_color: Color, edge_width: float, cell: float) -> Material:
	var own := material as ShaderMaterial
	if own == null or not (own.shader == ToonLook.SHADER or own.shader == ToonLook.FACE_SHADER or own.shader == PLAIN_SHADER):
		own = _plain(material)
	for pass_material: Material in [own, own.next_pass]:
		var shader_material := pass_material as ShaderMaterial
		if shader_material != null:
			shader_material.set_shader_parameter("dissolve_edge_color", edge_color)
			shader_material.set_shader_parameter("dissolve_edge_width", edge_width)
			shader_material.set_shader_parameter("dissolve_cell", cell)
	return own


static func _plain(source: Material) -> ShaderMaterial:
	var plain := ShaderMaterial.new()
	plain.shader = PLAIN_SHADER
	var base := source as BaseMaterial3D
	if base == null:
		return plain
	plain.set_shader_parameter("albedo", base.albedo_color)
	if base.albedo_texture != null:
		plain.set_shader_parameter("albedo_tex", base.albedo_texture)
	if base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		plain.set_shader_parameter("alpha_cut", ALPHA_CUT)
	if base.emission_enabled:
		var glow := base.emission * base.emission_energy_multiplier
		plain.set_shader_parameter("emission", Vector3(glow.r, glow.g, glow.b))
	return plain
