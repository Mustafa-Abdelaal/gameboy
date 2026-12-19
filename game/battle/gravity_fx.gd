class_name GravityFx
extends Node3D
## Draws one GravityFxLook from the moment it enters the tree, on game time (slow motion, pause and
## skip apply). Whoever added it removes it (FxSchedulePlayer). Each spawn drives only its own
## instance uniforms, so spawns share the materials. Presentation only.

const FEEDBACK := "res://content/presentation/feedback.tres"
## Swarms move in the shader, so the engine must not cull them by the unit mesh's box.
const SWARM_CULL_MARGIN := 40.0  # tune-ok

@export var look: GravityFxLook

var _t := 0.0
var _items: Array[Dictionary] = []  # {layer, node}
var _flash_strength := 1.0


func _ready() -> void:
	if look == null:
		return
	if not SaveStore.flashes_on():
		var feedback := load(FEEDBACK) as FeedbackLibrary
		_flash_strength = FlashLimiter.soft(feedback.flash_off_strength if feedback != null else 0.0)
	for layer in look.layers:
		if layer != null and layer.material != null:
			_build(layer)
	_apply()


func _process(delta: float) -> void:
	_t += delta
	_apply()


func _build(layer: GravityFxLayer) -> void:
	var node: GeometryInstance3D
	if layer.shape == GravityFxLayer.Shape.CHUNKS or layer.shape == GravityFxLayer.Shape.STREAKS:
		var swarm := MultiMeshInstance3D.new()
		swarm.multimesh = _swarm(layer)
		swarm.extra_cull_margin = SWARM_CULL_MARGIN
		node = swarm
	else:
		var mesh := MeshInstance3D.new()
		mesh.mesh = _mesh(layer.shape)
		mesh.extra_cull_margin = maxf(1.0, maxf(layer.size_start, layer.size_end))  # billboards and beams reach outside their flat box  # tune-ok
		node = mesh
	node.material_override = layer.material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = layer.offset
	node.rotation_degrees = layer.rotation_degrees
	node.visible = false
	add_child(node)
	_items.append({"layer": layer, "node": node})


func _apply() -> void:
	for item in _items:
		var layer: GravityFxLayer = item.layer
		var node: GeometryInstance3D = item.node
		var age := _t - layer.delay
		var f := age / maxf(layer.life, 0.001)  # tune-ok
		node.visible = f >= 0.0 and f < 1.0
		if not node.visible:
			continue
		var fade := 1.0
		if layer.fade_in > 0.0:
			fade *= clampf(f / layer.fade_in, 0.0, 1.0)
		if layer.fade_out > 0.0:
			fade *= clampf((1.0 - f) / layer.fade_out, 0.0, 1.0)
		if layer.flash:
			fade *= _flash_strength
		var grow := 1.0 - pow(1.0 - f, layer.grow_power) if layer.grow_power >= 1.0 else pow(f, 1.0 / layer.grow_power)
		var size := maxf(lerpf(layer.size_start, layer.size_end, grow), 0.001)  # tune-ok
		node.position = layer.offset + layer.travel * grow
		node.rotation_degrees = layer.rotation_degrees + layer.turn_degrees * grow
		if layer.spin_degrees_per_second != 0.0:
			node.rotate_object_local(Vector3.UP, deg_to_rad(layer.spin_degrees_per_second) * age)
		node.scale = Vector3(size, layer.height if layer.shape == GravityFxLayer.Shape.TUBE else size, size)
		node.set_instance_shader_parameter("fx_progress", f)
		node.set_instance_shader_parameter("fx_age", age)
		node.set_instance_shader_parameter("fx_fade", fade)


static func _mesh(shape: GravityFxLayer.Shape) -> Mesh:
	match shape:
		GravityFxLayer.Shape.FLAT:
			var plane := PlaneMesh.new()
			plane.size = Vector2.ONE
			return plane
		GravityFxLayer.Shape.SPHERE:
			var sphere := SphereMesh.new()
			sphere.radius = 0.5  # unit, sized by the layer  # tune-ok
			sphere.height = 1.0
			return sphere
		GravityFxLayer.Shape.TUBE:
			var tube := CylinderMesh.new()
			tube.top_radius = 0.5  # unit, sized by the layer  # tune-ok
			tube.bottom_radius = 0.5  # tune-ok
			tube.height = 1.0
			tube.cap_top = false
			tube.cap_bottom = false
			return tube
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	return quad


static func _swarm(layer: GravityFxLayer) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _chunk_mesh() if layer.shape == GravityFxLayer.Shape.CHUNKS else _mesh(GravityFxLayer.Shape.QUAD)
	mm.instance_count = layer.count
	var rng := RandomNumberGenerator.new()
	rng.seed = layer.seed_value
	for i in layer.count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	return mm


## A broken stone: an uneven eight-sided solid with flat faces, one metre across.
static func _chunk_mesh() -> Mesh:
	# Unit shape of the debris, not gameplay.
	var top := Vector3(0.08, 0.5, -0.05)  # tune-ok
	var bottom := Vector3(-0.1, -0.38, 0.06)  # tune-ok
	var ring: Array[Vector3] = [Vector3(0.42, 0.04, 0.02), Vector3(0.02, -0.1, 0.3), Vector3(-0.5, 0.1, -0.04), Vector3(0.06, 0.02, -0.34)]  # tune-ok
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		for face: Array in [[top, a, b], [bottom, b, a]]:
			var normal: Vector3 = (face[2] - face[0]).cross(face[1] - face[0]).normalized()  # tune-ok
			for v: Vector3 in face:
				st.set_normal(normal)
				st.add_vertex(v)
	return st.commit()
