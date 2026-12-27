class_name GravityFx
extends Node3D
## Draws one GravityFxLook from the moment it enters the tree, on game time (slow motion, pause and
## skip apply). Whoever added it removes it (FxSchedulePlayer). Each spawn drives only its own
## instance uniforms, so spawns share the materials. Presentation only.

const FEEDBACK := "res://content/presentation/feedback.tres"
## Swarms move in the shader, so the engine must not cull them by the unit mesh's box.
const SWARM_CULL_MARGIN := 40.0  # tune-ok

@export var look: GravityFxLook

## Set by ShaderWarmup before the scene is added: every layer is drawn at once, standing still.
var warming := false

var _t := 0.0
var _items: Array[Dictionary] = []  # {layer, node}
var _flash_strength := 1.0
var _soft := 1.0  # the strength of a flash FlashLimiter turns down
var _flash_asked := false  # a flash of this effect is on the screen and has asked FlashLimiter
var _flash_allowed := false


func _ready() -> void:
	if look == null:
		return
	var feedback := load(FEEDBACK) as FeedbackLibrary
	_soft = FlashLimiter.soft(feedback.flash_off_strength if feedback != null else 0.0)
	if not SaveStore.flashes_on():
		_flash_strength = _soft
	for layer in look.layers:
		if layer != null and layer.material != null:
			_build(layer)
	_apply()


func _exit_tree() -> void:
	_end_flash()


func _end_flash() -> void:
	if _flash_asked:
		_flash_asked = false
		FlashLimiter.end(self)


## How strong the flash layers show now. A gated look asks FlashLimiter once per flash.
func _flash_share() -> float:
	if look.flash_min_gap <= 0.0 or warming or _flash_strength < 1.0:
		return _flash_strength
	if not _flash_asked:
		_flash_asked = true
		_flash_allowed = FlashLimiter.begin(self, look.flash_min_gap)
	return 1.0 if _flash_allowed else _soft


func _process(delta: float) -> void:
	if warming:
		return
	_t += delta
	_apply()


func _build(layer: GravityFxLayer) -> void:
	var node: GeometryInstance3D
	if layer.is_swarm():
		var swarm := MultiMeshInstance3D.new()
		swarm.multimesh = _swarm(layer)
		swarm.extra_cull_margin = SWARM_CULL_MARGIN
		node = swarm
	else:
		var mesh := MeshInstance3D.new()
		match layer.shape:
			GravityFxLayer.Shape.CLUSTER:
				mesh.mesh = _cluster_mesh(layer.shards)
			GravityFxLayer.Shape.MESH:
				mesh.mesh = layer.mesh
			_:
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
	var flashing := false
	for item in _items:
		var layer: GravityFxLayer = item.layer
		var node: GeometryInstance3D = item.node
		var age := layer.life * 0.5 if warming else _t - layer.delay  # tune-ok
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
			fade *= _flash_share()
			flashing = true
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
	if not flashing:
		_end_flash()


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
	match layer.shape:
		GravityFxLayer.Shape.CHUNKS:
			mm.mesh = layer.mesh if layer.mesh != null else _chunk_mesh()
		GravityFxLayer.Shape.BLADES:
			mm.mesh = _blade_mesh()
		GravityFxLayer.Shape.SPIKES:
			# A shard one metre tall; the layer's size stays 1, the shader sizes each spike.
			mm.mesh = layer.mesh
		_:
			mm.mesh = _mesh(GravityFxLayer.Shape.QUAD)
	# Swords are spaced evenly round their ring, so their first number is their place in it.
	var in_order := layer.shape == GravityFxLayer.Shape.SPIKES or layer.shape == GravityFxLayer.Shape.BLADES or layer.shape == GravityFxLayer.Shape.BLADE_TRAILS
	mm.instance_count = layer.count
	var rng := RandomNumberGenerator.new()
	rng.seed = layer.seed_value
	for i in layer.count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		var random := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		if in_order:
			random.r = (i + 0.5) / layer.count  # tune-ok
		mm.set_instance_custom_data(i, random)
	return mm


## Our own crystals: per shard an uneven five-sided prism that narrows to a shoulder and ends in an
## off-centre point, with a short point below the base. COLOR marks the real edges (0 on an edge), UV.x
## is the height along the shard and UV.y a random number per face. CUSTOM0 holds the shard's base and
## its delay, so the shader can grow each shard out of its own base.
static func _cluster_mesh(shards: PackedVector3Array) -> Mesh:
	# Unit shape of one crystal, not gameplay: (turn in fifths, radius share) of the five ridges.
	var ridges: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(0.95, 0.72), Vector2(2.1, 0.96), Vector2(2.95, 0.68), Vector2(3.9, 0.9)]  # tune-ok
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # tune-ok
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for s in range(0, shards.size(), 3):  # tune-ok
		var base := shards[s]
		var tip := shards[s + 1]
		var radius := shards[s + 2].x  # tune-ok
		var custom := Color(base.x, base.y, base.z, shards[s + 2].y)  # tune-ok
		var axis := tip - base
		var up := axis.normalized()
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()  # tune-ok
		var front := side.cross(up)
		var twist := rng.randf() * TAU
		var low: Array[Vector3] = []
		var high: Array[Vector3] = []
		for ridge in ridges:
			var angle := twist + ridge.x / 5.0 * TAU  # tune-ok
			var out := (side * cos(angle) + front * sin(angle)) * ridge.y * radius
			low.append(base + out * 0.8)  # tune-ok
			high.append(base + axis * rng.randf_range(0.62, 0.8) + out)  # tune-ok
		var heel := base - up * radius * 0.6  # tune-ok
		for i in ridges.size():
			var n := (i + 1) % ridges.size()
			var shade := rng.randf()
			# The diagonal of each side is not an edge: its mark is pushed past 1.
			_crystal_face(st, custom, shade, [low[i], high[i], high[n]], [Color(1, 1, 0), Color(0, 1, 0), Color(0, 1, 1)], [0.0, 0.7, 0.7])  # tune-ok
			_crystal_face(st, custom, shade, [low[i], high[n], low[n]], [Color(1, 0, 1), Color(0, 1, 1), Color(0, 0, 1)], [0.0, 0.7, 0.0])  # tune-ok
			_crystal_face(st, custom, rng.randf(), [high[i], tip, high[n]], [Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1)], [0.7, 1.0, 0.7])  # tune-ok
			_crystal_face(st, custom, shade, [heel, low[i], low[n]], [Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1)], [0.0, 0.0, 0.0])
	return st.commit()


static func _crystal_face(st: SurfaceTool, custom: Color, shade: float, corners: Array, marks: Array, heights: Array) -> void:
	var normal: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()  # tune-ok
	for i in corners.size():
		st.set_color(marks[i])
		st.set_uv(Vector2(heights[i], shade))
		st.set_normal(normal)
		st.set_custom(0, custom)
		st.add_vertex(corners[i])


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


## Our own glass sword, one metre long: the point at the origin, the pommel up +Y. A leaf-shaped
## blade with a waist, a six-sided ring for a guard with two barbs, a thin grip and a gem pommel.
## UV.x is the part (0 blade, 1 guard and pommel, 2 grip), UV.y the height; COLOR.r is 1 on the edges.
static func _blade_mesh() -> Mesh:
	# Unit shape of the sword, not gameplay.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(0.2, 0.085, 0.024), Vector3(0.44, 0.045, 0.022), Vector3(0.7, 0.066, 0.02), Vector3(0.77, 0.028, 0.016)]  # tune-ok
	for i in profile.size() - 1:
		var a := _blade_section(profile[i])
		var b := _blade_section(profile[i + 1])
		for k in a.size():
			var n := (k + 1) % a.size()
			var edge_k := 1.0 if k % 2 == 0 else 0.0  # tune-ok
			var edge_n := 1.0 - edge_k
			_face(st, 0, [a[k], b[k], b[n]], [edge_k, edge_k, edge_n])
			_face(st, 0, [a[k], b[n], a[n]], [edge_k, edge_n, edge_n])
	var centre := Vector3(0.0, 0.825, 0.0)  # tune-ok
	var sides := 6  # tune-ok
	for i in sides:
		var u := Vector3(sin(TAU * i / sides), cos(TAU * i / sides), 0.0)
		var v := Vector3(sin(TAU * (i + 1) / sides), cos(TAU * (i + 1) / sides), 0.0)
		for z: float in [-0.013, 0.013]:  # tune-ok
			var depth := Vector3(0.0, 0.0, z)
			_face(st, 1, [centre + u * 0.092 + depth, centre + v * 0.092 + depth, centre + v * 0.058 + depth], [1.0, 1.0, 0.0])  # tune-ok
			_face(st, 1, [centre + u * 0.092 + depth, centre + v * 0.058 + depth, centre + u * 0.058 + depth], [1.0, 0.0, 0.0])  # tune-ok
		var deep := Vector3(0.0, 0.0, 0.013)  # tune-ok
		for r: float in [0.092, 0.058]:  # tune-ok
			_face(st, 1, [centre + u * r - deep, centre + v * r - deep, centre + v * r + deep], [1.0, 1.0, 1.0])
			_face(st, 1, [centre + u * r - deep, centre + v * r + deep, centre + u * r + deep], [1.0, 1.0, 1.0])
	for side: float in [-1.0, 1.0]:
		_spike(st, Vector3(side * 0.082, 0.83, 0.0), Vector3(side * 0.15, 0.62, 0.0), 0.022)  # tune-ok
	_spike(st, Vector3(0.0, 0.965, 0.0), Vector3(0.0, 0.92, 0.0), 0.03)  # tune-ok
	_spike(st, Vector3(0.0, 0.965, 0.0), Vector3(0.0, 1.02, 0.0), 0.03)  # tune-ok
	for i in sides:
		var u := Vector3(cos(TAU * i / sides), 0.0, sin(TAU * i / sides)) * 0.016  # tune-ok
		var v := Vector3(cos(TAU * (i + 1) / sides), 0.0, sin(TAU * (i + 1) / sides)) * 0.016  # tune-ok
		var low := Vector3(0.0, 0.88, 0.0)  # tune-ok
		var high := Vector3(0.0, 0.95, 0.0)  # tune-ok
		_face(st, 2, [low + u, low + v, high + v], [0.0, 0.0, 0.0])  # tune-ok
		_face(st, 2, [low + u, high + v, high + u], [0.0, 0.0, 0.0])  # tune-ok
	return st.commit()


## The four corners of the blade at one height (x of `at`): edge, ridge, edge, ridge.
static func _blade_section(at: Vector3) -> Array[Vector3]:
	return [Vector3(-at.y, at.x, 0.0), Vector3(0.0, at.x, at.z), Vector3(at.y, at.x, 0.0), Vector3(0.0, at.x, -at.z)]


## A thin four-sided point from a square base to a tip.
static func _spike(st: SurfaceTool, base: Vector3, tip: Vector3, half: float) -> void:
	var along := (tip - base).normalized()
	var across := along.cross(Vector3(0.0, 0.0, 1.0)).normalized() * half
	var through := Vector3(0.0, 0.0, half * 0.6)  # tune-ok
	var corners: Array[Vector3] = [base + across, base + through, base - across, base - through]
	for k in corners.size():
		_face(st, 1, [corners[k], corners[(k + 1) % corners.size()], tip], [0.0, 0.0, 1.0])


static func _face(st: SurfaceTool, part: int, corners: Array, edges: Array) -> void:
	var normal: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()  # tune-ok
	for i in corners.size():
		st.set_color(Color(edges[i], 0.0, 0.0))
		st.set_uv(Vector2(part, (corners[i] as Vector3).y))
		st.set_normal(normal)
		st.add_vertex(corners[i])
