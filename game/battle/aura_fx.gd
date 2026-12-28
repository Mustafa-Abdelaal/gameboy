class_name AuraFx
extends Node3D
## Draws an AuraLook on a skeleton: puffs of fire that follow its bones and one flickering light.
## CombatantView adds it for a skin with an `aura` and calls stop() on defeat. Presentation only.

var _look: AuraLook
var _skeleton: Skeleton3D
var _items: Array[Dictionary] = []  # {emitter, node, from, to}
var _light: OmniLight3D
var _light_bone := -1
var _t := 0.0
var _fade := 1.0
var _strength := 1.0
var _stopped := false


func setup(look: AuraLook, skeleton: Skeleton3D) -> void:
	_look = look
	_skeleton = skeleton
	process_priority = 100  # after the fighters have moved this frame  # tune-ok
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	for e in look.emitters:
		var from := skeleton.find_bone(e.bone) if e != null else -1
		if from < 0:
			continue
		var node := _particles(e, mesh, look.material)
		add_child(node)
		_items.append({"emitter": e, "node": node, "from": from, "to": skeleton.find_bone(e.bone_to) if not e.bone_to.is_empty() else -1})
	_light_bone = skeleton.find_bone(look.light_bone) if not look.light_bone.is_empty() else -1
	if _light_bone >= 0 and look.light_energy > 0.0:
		_light = OmniLight3D.new()
		_light.light_color = look.light_color
		_light.omni_range = look.light_range
		_light.shadow_enabled = false
		add_child(_light)
	set_phase(0)


## How much of the fire shows in phase `index` (AuraLook.phase_strength).
func set_phase(index: int) -> void:
	if _look.phase_strength.is_empty():
		return
	_strength = _look.phase_strength[mini(index, _look.phase_strength.size() - 1)]
	for item in _items:
		(item["node"] as CPUParticles3D).color = Color(1.0, 1.0, 1.0, _strength)


## The fire goes out: no new puffs, the light fades.
func stop() -> void:
	_stopped = true
	for item in _items:
		(item["node"] as CPUParticles3D).emitting = false


static func _particles(e: AuraEmitter, mesh: Mesh, material: Material) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.material_override = material
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.top_level = true
	p.local_coords = e.follow
	p.amount = e.amount
	p.lifetime = e.life
	p.preprocess = e.life
	p.randomness = 0.5  # tune-ok
	p.lifetime_randomness = 0.3  # tune-ok
	p.direction = Vector3.UP
	p.spread = 20.0  # tune-ok
	p.gravity = Vector3(0.0, e.rise, 0.0)
	p.initial_velocity_min = e.rise * 0.5  # tune-ok
	p.initial_velocity_max = e.rise
	p.scale_amount_min = e.size_min
	p.scale_amount_max = e.size_max
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.6))  # tune-ok
	shrink.add_point(Vector2(0.3, 1.0))  # tune-ok
	shrink.add_point(Vector2(1.0, 0.35))  # tune-ok
	p.scale_amount_curve = shrink
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])  # tune-ok
	ramp.colors = PackedColorArray([e.color_young, e.color_mid, e.color_old])
	p.color_ramp = ramp
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = maxf(e.radius, 0.001)  # tune-ok
	return p


func _process(delta: float) -> void:
	if _skeleton == null or not is_instance_valid(_skeleton):
		return
	_t += delta
	if _stopped:
		_fade = maxf(_fade - delta / _look.fade_out, 0.0)
	for item in _items:
		var e: AuraEmitter = item["emitter"]
		var node: CPUParticles3D = item["node"]
		var at := _bone_position(item["from"])
		if item["to"] >= 0 or not e.bone_end.is_zero_approx():
			var end := _bone_position(item["to"]) if item["to"] >= 0 else _bone_position(item["from"], e.bone_end)
			var along := end - at
			var length := along.length()
			at += along * 0.5  # tune-ok
			if length > 0.001:  # tune-ok
				var z := along / length
				var side := z.cross(Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).normalized()  # tune-ok
				node.global_basis = Basis(side, z.cross(side), z)
				node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
				node.emission_box_extents = Vector3(e.radius, e.radius, length * 0.5)  # tune-ok
				# Up stays the world's up, whatever way the box lies.
				node.direction = node.global_basis.inverse() * Vector3.UP
				if e.follow:
					node.gravity = node.direction * e.rise
		node.global_position = at + e.offset
	if _light != null:
		var wave := 0.5 + 0.25 * sin(_t * _look.flicker_speed * TAU) + 0.25 * sin(_t * _look.flicker_speed * 2.7)  # tune-ok
		_light.light_energy = _look.light_energy * (1.0 - _look.flicker * wave) * _fade * _strength
		_light.global_position = _bone_position(_light_bone)


func _bone_position(index: int, local := Vector3.ZERO) -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(index) * local)
