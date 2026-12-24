class_name WornLook
extends SkeletonModifier3D
## Shows what a `wear` cue puts on a fighter for a moment: comic soot smudges on the face, a crooked hat. Each comes,
## stays and goes softly, on the fighter's own clock, so a hit-stop holds it. Runs after the head turn, before the
## cloth springs (CombatantView._add_bone_helper, kind "worn"). Look and numbers: BodyCueConfig, "Worn".

const SOOT := &"soot"
const CROOKED_HAT := &"crooked_hat"
const SHADER := preload("res://game/battle/soot.gdshader")

## One thing worn: x = seconds to come, y = to stay, z = to go.
class Worn:
	var times := Vector3.ZERO
	var t := 0.0
	var top := 1.0  # where the going starts from

	func amount() -> float:
		if t < times.x:
			return smoothstep(0.0, times.x, t)
		var gone := t - times.x - times.y
		return top if gone <= 0.0 else top * (1.0 - smoothstep(0.0, times.z, gone))

	func is_over() -> bool:
		return t >= times.x + times.y + times.z

var settings: BodyCueConfig
var head := -1  # the head bone
var soot_meshes: Array[StringName] = []  # this body's own, see SkinData
var hat_bones: Array[StringName] = []

var _worn: Dictionary[StringName, Worn] = {}
var _meshes: Array[MeshInstance3D] = []  # what the soot is on
var _was: Array[Material] = []  # the overlay each of them had
var _soot: ShaderMaterial
var _face := Transform3D.IDENTITY  # the square of the smudges on the skeleton at rest, 1 = its side


## True when this body has what `look` is worn on: the meshes of a face, or the bones of a hat.
func can_wear(look: StringName) -> bool:
	return not (_face_meshes() if look == SOOT else _hat()).is_empty()


## Shows `look` (SOOT or CROOKED_HAT). `times`: seconds to come, to stay and to go.
func wear(look: StringName, times: Vector3) -> void:
	var worn := Worn.new()
	worn.times = times
	_worn[look] = worn
	if look == SOOT:
		_put_soot_on()


func amount_of(look: StringName) -> float:
	return _worn[look].amount() if _worn.has(look) else 0.0


## The move is over: what is still there goes within `seconds`.
func leave(seconds: float) -> void:
	for look in _worn:
		var worn := _worn[look]
		var top := worn.amount()
		worn.times.z = minf(seconds, worn.times.z)
		if worn.t <= worn.times.x + worn.times.y:
			worn.t = worn.times.x + worn.times.y
			worn.top = top


## Everything off at once (a teleport, a restart).
func reset() -> void:
	_worn.clear()
	_take_soot_off()


func advance(delta: float) -> void:
	for look: StringName in _worn.keys():
		_worn[look].t += delta
		if _worn[look].is_over():
			_worn.erase(look)
			if look == SOOT:
				_take_soot_off()


func _process_modification_with_delta(delta: float) -> void:
	if _worn.is_empty():
		return
	advance(delta)
	var sk := get_skeleton()
	if sk == null or head < 0:
		return
	var turned := sk.get_bone_global_pose(head) * sk.get_bone_global_rest(head).affine_inverse()  # the head against its rest
	if _worn.has(CROOKED_HAT):
		_tilt_hat(sk, turned.basis.orthonormalized(), amount_of(CROOKED_HAT))
	if _soot != null:
		_soot.set_shader_parameter("to_face", Projection((sk.global_transform * turned * _face).affine_inverse()))
		_soot.set_shader_parameter("amount", amount_of(SOOT))


## Turns the hat's bones together around the first of them, to the side and back, and lets it sink a little.
func _tilt_hat(sk: Skeleton3D, turned: Basis, amount: float) -> void:
	var bones := _hat()
	if bones.is_empty():
		return
	var pivot := sk.get_bone_global_pose(bones[0]).origin
	var tilt := Basis(turned.z.normalized(), deg_to_rad(settings.hat_tilt_degrees) * amount) \
			* Basis(turned.x.normalized(), -deg_to_rad(settings.hat_back_degrees) * amount)
	var sunk := turned * settings.hat_shift * amount
	for bone in bones:
		var pose := sk.get_bone_global_pose(bone)
		sk.set_bone_global_pose(bone, Transform3D(tilt * pose.basis, pivot + tilt * (pose.origin - pivot) + sunk))


func _hat() -> Array[int]:
	var bones: Array[int] = []
	var sk := get_skeleton()
	if sk == null:
		return bones
	for bone_name in hat_bones:
		var bone := sk.find_bone(bone_name)
		if bone >= 0:
			bones.append(bone)
	return bones


func _face_meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var sk := get_skeleton()
	if sk == null:
		return out
	for node: Node in sk.find_children("*", "MeshInstance3D", true, false) + sk.get_parent().find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and not out.has(mesh) and StringName(mesh.name) in soot_meshes:
			out.append(mesh)
	return out


func _put_soot_on() -> void:
	_take_soot_off()
	var sk := get_skeleton()
	if sk == null:
		return
	var box := AABB()
	for mesh in _face_meshes():
		var own := sk.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = own if _meshes.is_empty() else box.merge(own)
		_meshes.append(mesh)
	if _meshes.is_empty():
		return
	_face = Transform3D(Basis.from_scale(Vector3.ONE * box.size.y), box.get_center())
	_soot = ShaderMaterial.new()
	_soot.shader = SHADER
	_soot.set_shader_parameter("mask", settings.soot_picture)
	_soot.set_shader_parameter("color", settings.soot_color)
	_soot.set_shader_parameter("amount", 0.0)
	_soot.next_pass = _meshes[0].material_overlay  # the hit flash stays on top
	for mesh in _meshes:
		_was.append(mesh.material_overlay)
		mesh.material_overlay = _soot


func _take_soot_off() -> void:
	for i in _meshes.size():
		if is_instance_valid(_meshes[i]) and _meshes[i].material_overlay == _soot:
			_meshes[i].material_overlay = _was[i]
	_meshes.clear()
	_was.clear()
	_soot = null
