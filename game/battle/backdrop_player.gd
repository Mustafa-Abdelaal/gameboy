class_name BackdropPlayer
extends Node3D
## Shows one MoveBackdrop: a sky all around the camera and a ground under the fighters, in place of the arena, and
## its light over the arena's. FxSchedulePlayer steps it with the time of the schedule and calls `leave` when the
## schedule ends or is stopped (skip, restart, next move, end of the battle). `leave` gives everything back at once,
## and so does taking this node out of the tree. Presentation only.

const SKY := preload("res://game/battle/backdrop_sky.gdshader")
const GROUND := preload("res://game/battle/backdrop_ground.gdshader")
const SKY_METRES := 90.0  # inside the camera's far end  # tune-ok
const GROUND_LIFT := 0.012  # over the arena's floor, under its marks  # tune-ok

var backdrop: MoveBackdrop
## The one owner of the battle's light; null (a test bench) = the light stays.
var lighting: LightingDirector
var arena: Array[Node] = []
var actor: Node3D
var target: Node3D
var camera: Camera3D

var _sky: MeshInstance3D
var _ground: MeshInstance3D
var _hidden: Array[Node3D] = []
var _shown := false


## A small sky and ground, for the shader warm-up.
static func sample() -> Node3D:
	var out := Node3D.new()
	for shader: Shader in [SKY, GROUND]:
		var node := MeshInstance3D.new()
		node.mesh = BoxMesh.new()
		var material := ShaderMaterial.new()
		material.shader = shader
		node.material_override = material
		out.add_child(node)
	return out


func _exit_tree() -> void:
	leave()


## True while any of it is on the screen.
func is_shown() -> bool:
	return _shown


## The picture for second `t` of the schedule.
func step(t: float) -> void:
	var share := backdrop.share_at(t)
	if share <= 0.0:
		leave()
		return
	if not _shown:
		_shown = true
		_build()
	if share >= 1.0:
		_hide_arena()
	else:
		_show_arena()
	var look := backdrop.look_at(t)
	if lighting != null:
		lighting.set_overlay(look.light, share)
	_place()
	_paint(look, share, t)


## The arena and its light are back, the sky and the ground are gone.
func leave() -> void:
	if not _shown:
		return
	_shown = false
	_show_arena()
	if is_instance_valid(lighting):
		lighting.set_overlay(null, 0.0)
	for node: MeshInstance3D in [_sky, _ground]:
		node.queue_free()
		node.visible = false
	_sky = null
	_ground = null


func _build() -> void:
	var ball := SphereMesh.new()
	ball.radius = SKY_METRES
	ball.height = SKY_METRES * 2.0  # tune-ok
	_sky = _mesh(ball, SKY, Material.RENDER_PRIORITY_MIN)
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * SKY_METRES * 2.0  # tune-ok
	_ground = _mesh(disc, GROUND, Material.RENDER_PRIORITY_MIN + 1)


## Drawn before every effect, so nothing see-through ever hides behind it.
func _mesh(mesh: Mesh, shader: Shader, priority: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = SKY_METRES
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = priority
	node.material_override = material
	add_child(node)
	return node


func _place() -> void:
	var eye := _eye()
	_sky.global_transform = Transform3D(Basis.IDENTITY, eye)
	var floor_y := actor.global_position.y if is_instance_valid(actor) else 0.0
	_ground.global_transform = Transform3D(Basis.IDENTITY, Vector3(eye.x, _floor_y(floor_y) + GROUND_LIFT, eye.z))


func _eye() -> Vector3:
	return camera.global_position if is_instance_valid(camera) else Vector3.ZERO


## The floor under the fight: a fighter that jumps does not lift it.
func _floor_y(otherwise: float) -> float:
	return minf(otherwise, target.global_position.y) if is_instance_valid(target) else otherwise


func _paint(look: BackdropKey, share: float, t: float) -> void:
	var from := actor.global_position if is_instance_valid(actor) else Vector3.ZERO
	var to := target.global_position if is_instance_valid(target) else from
	var sky := _sky.material_override as ShaderMaterial
	sky.set_shader_parameter(&"share", share)
	sky.set_shader_parameter(&"seconds", t)
	sky.set_shader_parameter(&"color_top", look.sky_top)
	sky.set_shader_parameter(&"color_middle", look.sky_middle)
	sky.set_shader_parameter(&"color_horizon", look.sky_horizon)
	sky.set_shader_parameter(&"stars", look.stars)
	sky.set_shader_parameter(&"clouds", look.clouds)
	sky.set_shader_parameter(&"color_cloud", look.cloud_color)
	sky.set_shader_parameter(&"color_light", look.cloud_light)
	sky.set_shader_parameter(&"storm", to - _eye())
	sky.set_shader_parameter(&"cloud_speed", backdrop.cloud_speed)
	sky.set_shader_parameter(&"cloud_twist", backdrop.cloud_twist)
	sky.set_shader_parameter(&"cloud_size", backdrop.cloud_size)
	var ground := _ground.material_override as ShaderMaterial
	ground.set_shader_parameter(&"share", share)
	ground.set_shader_parameter(&"color_ground", look.ground)
	ground.set_shader_parameter(&"color_far", look.sky_horizon)
	ground.set_shader_parameter(&"color_pool", look.pool)
	ground.set_shader_parameter(&"pool_metres", look.pool_metres)
	ground.set_shader_parameter(&"pool_centre", from.lerp(to, look.pool_at))
	ground.set_shader_parameter(&"grain", backdrop.ground_grain)
	ground.set_shader_parameter(&"far_metres", SKY_METRES)


## Floor, props, particles and the lamps of the arena. What was hidden already stays hidden afterwards.
func _hide_arena() -> void:
	if not _hidden.is_empty():
		return
	for root in arena:
		if not is_instance_valid(root):
			continue
		var found := root.find_children("*", "Node3D", true, false)
		found.append(root)
		for node: Node in found:
			if (node is GeometryInstance3D or node is OmniLight3D or node is SpotLight3D) and node.visible:
				node.visible = false
				_hidden.append(node)


func _show_arena() -> void:
	for node in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_hidden.clear()
