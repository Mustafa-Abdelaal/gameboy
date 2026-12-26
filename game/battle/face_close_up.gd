class_name FaceCloseUp
extends Node
## A face in close-up (H09): draws the brows and lashes through the hero's own fringe, and on a camera cut to
## a big face gives it a light of its own. Presentation only; every number is in CloseUpLook. It watches the
## camera itself, so it runs on frames, not on the fighter's clock: a hit-stop changes nothing.

const THROUGH_SHADER := preload("res://game/battle/toon_through.gdshader")
const FRINGE_LINE := "stencil_mode write, compare_always, 4;\n"
## After the camera has moved in the same frame.
const PRIORITY := 100  # tune-ok

static var _fringe_shaders: Dictionary = {}  # Shader -> the same shader, writing the fringe's stencil

var data: CloseUpLook
var model: Node3D
var skeleton: Skeleton3D
var head := -1
## The fighter's head turn on top of the pose (HeadLook.world_turn), or empty.
var head_turn := Callable()
var faces: Array[MeshInstance3D] = []
var through: Array[MeshInstance3D] = []
var on := false
var _side := 1.0
var _key: DirectionalLight3D  # the stage's brightest light at the last cut
var _camera: Camera3D
var _at := Transform3D.IDENTITY
var _fov := 0.0


## The helper for this model, or null when there is no data, no head bone or no face mesh known for it.
## The caller adds it anywhere under the fighter, after the toon materials are on.
static func create(look: CloseUpLook, skin: SkinData, model_root: Node3D, bones: Skeleton3D) -> FaceCloseUp:
	if look == null or skin == null or model_root == null or bones == null:
		return null
	var index := bones.find_bone(look.head_bone)
	var entry := look.face_for_any(skin.lineage_ids())
	var names: Array[StringName] = entry.face_meshes.duplicate() if entry != null else ([] as Array[StringName])
	if names.is_empty() and skin.toon_preset != null:
		for s in skin.toon_preset.surfaces:
			if s != null and s.kind == ToonSurface.Kind.FACE:
				names.append(StringName(s.mesh_name))
	var out := FaceCloseUp.new()
	out.faces = _meshes(model_root, names)
	if index < 0 or out.faces.is_empty():
		out.free()
		return null
	out.name = "FaceCloseUp"
	out.data = look
	out.model = model_root
	out.skeleton = bones
	out.head = index
	out.process_priority = PRIORITY
	out.process_mode = Node.PROCESS_MODE_ALWAYS
	if entry != null and look.through_strength > 0.0:
		out._show_through(entry)
	return out


static func _meshes(root: Node3D, names: Array[StringName]) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in root.find_children("*", "MeshInstance3D", true, false):
		if names.has(StringName(node.name)):
			out.append(node as MeshInstance3D)
	return out


func _show_through(entry: CloseUpFace) -> void:
	for mesh in _meshes(model, entry.fringe_meshes):
		for si in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(si) as ShaderMaterial
			if source != null:
				var marked := source.duplicate() as ShaderMaterial
				marked.shader = _fringe_shader(source.shader)
				mesh.set_surface_override_material(si, marked)
	for mesh in _meshes(model, entry.through_meshes + entry.marked_meshes):
		var source := mesh.get_active_material(0) as ShaderMaterial
		if source == null:
			continue
		var whole := entry.through_meshes.has(StringName(mesh.name))
		var pass_material := _through_material(source, entry, whole)
		pass_material.next_pass = source.next_pass  # the ink outline stays
		if whole and entry.through_thicken > 0.0:
			var higher := pass_material.duplicate() as ShaderMaterial
			higher.set_shader_parameter("lift", entry.through_thicken)
			pass_material.next_pass = higher
		var own := source.duplicate() as ShaderMaterial
		own.next_pass = pass_material
		mesh.set_surface_override_material(0, own)
		through.append(mesh)


func _through_material(source: ShaderMaterial, entry: CloseUpFace, whole: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = THROUGH_SHADER
	m.set_shader_parameter("base_tex", source.get_shader_parameter("base_tex"))
	var cut: Variant = source.get_shader_parameter("alpha_cut")
	m.set_shader_parameter("alpha_cut", 0.0 if cut == null else cut)
	m.set_shader_parameter("whole", whole)
	var areas := PackedVector4Array()
	areas.resize(4)  # tune-ok
	for i in mini(entry.through_uv.size(), areas.size()):
		var r := entry.through_uv[i]
		areas[i] = Vector4(r.position.x, r.position.y, r.end.x, r.end.y)
	m.set_shader_parameter("areas", areas)
	m.set_shader_parameter("dark_below", entry.dark_below)
	m.set_shader_parameter("tint", entry.through_tint)
	m.set_shader_parameter("reach", data.through_reach)
	m.set_shader_parameter("shade", data.through_shade)
	return m


static func _fringe_shader(source: Shader) -> Shader:
	if not _fringe_shaders.has(source):
		var copy := Shader.new()
		copy.code = source.code.replace("render_mode ", FRINGE_LINE + "render_mode ")
		_fringe_shaders[source] = copy
	return _fringe_shaders[source]


func _process(_delta: float) -> void:
	update(get_viewport().get_camera_3d())


## Looks at the camera once: a cut decides whether the face light is on, then the meshes get this frame's values.
func update(camera: Camera3D) -> void:
	if camera == null or not skeleton.is_inside_tree():
		return
	var now := camera.global_transform
	var cut := camera != _camera or now.origin.distance_to(_at.origin) > data.cut_metres \
			or rad_to_deg(now.basis.get_rotation_quaternion().angle_to(_at.basis.get_rotation_quaternion())) > data.cut_degrees \
			or absf(camera.fov - _fov) > data.cut_fov_degrees
	_camera = camera
	_at = now
	_fov = camera.fov

	var bone := skeleton.global_transform * skeleton.get_bone_global_pose(head)
	var turn := (skeleton.get_bone_global_pose(head).basis * skeleton.get_bone_global_rest(head).basis.inverse()).orthonormalized()
	turn = skeleton.global_basis.orthonormalized() * turn
	if head_turn.is_valid():
		turn = (head_turn.call() as Basis) * turn
	var forward := (turn * Vector3.BACK).normalized()
	var right := (turn * Vector3.LEFT).normalized()
	var up := right.cross(forward).normalized()
	var to_camera := (now.origin - bone.origin).normalized()

	if cut:
		on = share(camera, bone.origin) >= data.face_share
		_side = 1.0 if to_camera.dot(right) >= 0.0 else -1.0
		_key = _brightest(camera.get_viewport()) if on else null

	var yaw := deg_to_rad(data.light_yaw_degrees)
	var pitch := deg_to_rad(data.light_pitch_degrees)
	var from := (forward * cos(yaw) + right * _side * sin(yaw)) * cos(pitch) + up * sin(pitch)
	var light := Vector4(from.x, from.y, from.z, 1.0) if on else Vector4.ZERO
	var colour := face_colour(_key)
	var level := Vector4(colour.r, colour.g, colour.b, data.light_cap)
	for mesh in faces:
		mesh.set_instance_shader_parameter("face_light", light)
		mesh.set_instance_shader_parameter("face_level", level)
	if through.is_empty():
		return
	var fade := through_fade(to_camera, forward, up)
	for mesh in through:
		mesh.set_instance_shader_parameter("through_fade", fade)


static func _brightest(root: Node) -> DirectionalLight3D:
	var best: DirectionalLight3D = null
	for node in root.find_children("*", "DirectionalLight3D", true, false):
		var lamp := node as DirectionalLight3D
		if (lamp.light_cull_mask & ToonLook.layer_mask()) == 0:
			continue  # a lamp that skips the heroes (the stage's rim light) never lit the neck
		if lamp.visible and (best == null or lamp.light_energy > best.light_energy):
			best = lamp
	return best


## The close-up light's level and colour (linear) under this key light (null = a plain white one).
func face_colour(key: DirectionalLight3D) -> Color:
	var lit := Color.WHITE  # tune-ok
	if is_instance_valid(key):
		lit = key.light_color.srgb_to_linear() * key.light_energy
	var luma := maxf(lit.get_luminance(), 0.001)  # tune-ok
	var hue := Color.WHITE.lerp(lit / luma, data.light_tint)  # tune-ok
	return hue * clampf(luma * data.light_energy, data.light_floor, data.light_max)


## How much of a brow shows through the fringe from this way: full from in front, 0 at the gone angles.
func through_fade(to_camera: Vector3, forward: Vector3, up: Vector3) -> float:
	var rise := asin(clampf(to_camera.dot(up), -1.0, 1.0))
	var flat := to_camera - up * to_camera.dot(up)
	var round_to := flat.angle_to(forward)
	var by_yaw := 1.0 - (1.0 - cos(round_to)) / (1.0 - cos(deg_to_rad(data.through_gone_yaw_degrees)))
	var by_pitch := 1.0 - (1.0 - cos(rise)) / (1.0 - cos(deg_to_rad(data.through_gone_pitch_degrees)))
	return maxf(0.0, minf(data.through_strength, minf(by_yaw, by_pitch)))


## The face's height on screen as a share of the picture's height; 0 when the camera does not see it.
func share(camera: Camera3D, middle: Vector3) -> float:
	if not camera.is_position_in_frustum(middle):
		return 0.0
	var half := camera.global_basis.y.normalized() * data.face_metres * 0.5 * skeleton.global_basis.get_scale().y  # tune-ok
	var tall := camera.unproject_position(middle + half).distance_to(camera.unproject_position(middle - half))
	return tall / camera.get_viewport().get_visible_rect().size.y
