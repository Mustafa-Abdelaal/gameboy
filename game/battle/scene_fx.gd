class_name SceneFx
extends Node3D
## Plays a SceneFxLook at its own position: camera-facing glows, meshes and spark bursts that
## grow, peak and fade, then removes itself. Runs on game time, so slow motion and pause apply.
## Instantiating the scene again restarts it (replay in rehearsal mode does that).

@export var look: SceneFxLook
## Extra size multiplier set by whoever plays the effect (the effect style's hit_scene_scale).
var size_scale := 1.0

var _t := 0.0
var _items: Array[Dictionary] = []


func _ready() -> void:
	if look == null:
		queue_free()
		return
	for layer in look.layers:
		if layer != null:
			_build(layer)


func _build(layer: SceneFxLayer) -> void:
	var node: Node3D
	var mat: StandardMaterial3D = null
	if layer.shape == SceneFxLayer.Shape.SPARKS:
		node = _sparks(layer)
	else:
		var mi := MeshInstance3D.new()
		match layer.shape:
			SceneFxLayer.Shape.QUAD:
				var q := QuadMesh.new()
				q.size = Vector2.ONE
				mi.mesh = q
			SceneFxLayer.Shape.SPHERE:
				var s := SphereMesh.new()
				s.radius = 0.5  # unit sphere, sized by the layer  # tune-ok
				s.height = 1.0
				mi.mesh = s
			SceneFxLayer.Shape.MESH:
				mi.mesh = _first_mesh(layer.mesh_scene)
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if layer.additive:
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		if layer.texture != null:
			mat.albedo_texture = layer.texture
		if layer.billboard and layer.shape == SceneFxLayer.Shape.QUAD:
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mi.material_override = mat
		node = mi
	node.visible = false
	node.position = layer.offset * look.scale * size_scale
	node.rotation_degrees = layer.rotation_degrees
	add_child(node)
	_items.append({"layer": layer, "node": node, "mat": mat})


func _first_mesh(scene: PackedScene) -> Mesh:
	if scene == null:
		return null
	var root := scene.instantiate()
	var found: Mesh = null
	var stack: Array = [root]
	while not stack.is_empty() and found == null:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			found = (n as MeshInstance3D).mesh
		stack.append_array(n.get_children())
	root.free()
	return found


func _sparks(layer: SceneFxLayer) -> Node3D:
	var k := look.scale * size_scale
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = layer.spark_count
	p.lifetime = layer.life
	p.direction = Vector3.UP
	p.spread = layer.spark_spread_degrees
	p.initial_velocity_min = layer.spark_speed * layer.spark_speed_min_share * k
	p.initial_velocity_max = layer.spark_speed * k
	p.gravity = Vector3.ZERO
	p.damping_min = layer.spark_speed * layer.spark_damping_min_share * k
	p.damping_max = layer.spark_speed * layer.spark_damping_max_share * k
	var m := QuadMesh.new()
	m.size = Vector2.ONE * layer.spark_size * k
	p.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	if layer.additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = layer.texture
	mat.vertex_color_use_as_albedo = true
	# The boost goes in the material (a float), so it multiplies the particle tint and is not clamped.
	mat.albedo_color = Color(layer.brightness, layer.brightness, layer.brightness, 1.0)
	p.material_override = mat
	p.color = layer.color
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)  # fade ramp; the tint is layer.color  # tune-ok
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	return p


func _process(delta: float) -> void:
	_t += delta
	var done := true
	var k := look.scale * size_scale
	for it in _items:
		var layer: SceneFxLayer = it.layer
		var node: Node3D = it.node
		var local := _t - layer.delay
		if local < 0.0:
			done = false
			continue
		if local >= layer.life:
			if node.visible and not it.get("sparks_started", false):
				node.visible = false
			if layer.shape == SceneFxLayer.Shape.SPARKS and local < layer.life + 0.05:  # grace frames before cleanup  # tune-ok
				done = false
			continue
		done = false
		var f := local / layer.life
		if layer.shape == SceneFxLayer.Shape.SPARKS:
			if not it.get("sparks_started", false):
				it["sparks_started"] = true
				node.visible = true
				(node as CPUParticles3D).emitting = true
			continue
		node.visible = true
		var grow := 1.0 - pow(1.0 - f, layer.grow_power)
		var size := lerpf(layer.size_start, layer.size_end, grow) * k
		node.scale = Vector3.ONE * maxf(size, 0.001)  # avoid a zero scale  # tune-ok
		var a := f / layer.peak if (layer.peak > 0.0 and f < layer.peak) else 1.0 - (f - layer.peak) / maxf(1.0 - layer.peak, 0.001)  # avoid dividing by zero  # tune-ok
		var c := layer.color
		c.a *= clampf(a, 0.0, 1.0)
		c.r *= layer.brightness
		c.g *= layer.brightness
		c.b *= layer.brightness
		(it.mat as StandardMaterial3D).albedo_color = c
		if layer.spin_degrees_per_second != 0.0 and not layer.billboard:
			node.rotate_object_local(Vector3.UP, deg_to_rad(layer.spin_degrees_per_second) * delta)
	if done and _t > 0.0:
		queue_free()
