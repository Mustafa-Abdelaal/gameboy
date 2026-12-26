class_name CompanionBody
extends Node3D
## The model of a CompanionLook on the stage: its toon materials, glow, clips, and how it dissolves in and out. Whoever owns
## it moves it and calls `show_clip` once a frame. Its materials are its own, so a hero with the same model keeps theirs.

const GLOW_SHADER := preload("res://game/battle/companion_glow.gdshader")
## A clip that is not a loop stops this many seconds before its end: at the very end the player would let go of it.
const LAST := 0.001  # tune-ok

var look: CompanionLook
var anim: AnimationPlayer
var skeleton: Skeleton3D
## 0 = solid .. 1 = gone.
var gone := 0.0

var _model: Node3D
var _meshes: Array[MeshInstance3D] = []
var _faces: Array[MeshInstance3D] = []
var _head := -1
var _glow: ShaderMaterial
var _dissolve := Dissolve.new()
var _dissolving := false
var _clip: StringName
var _names: Array = []


static func create(from: CompanionLook) -> CompanionBody:
	var body := CompanionBody.new()
	body.look = from
	body._build()
	return body


func _build() -> void:
	_model = look.model_scene.instantiate()
	_model.scale = Vector3.ONE * look.scale
	_model.rotation_degrees.y = look.yaw_degrees
	_model.position.y = -Content.registry.floor_offset(look.model_scene.resource_path) * look.scale  # soles on the floor
	add_child(_model)
	anim = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_names = Array(anim.get_animation_list())
	var skeletons := _model.find_children("*", "Skeleton3D", true, false)
	skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	_meshes.assign(_model.find_children("*", "MeshInstance3D", true, false))
	var toon := ToonLook.apply(_meshes, look.toon_preset)
	for mesh in toon:
		_own_materials(mesh)
		if look.toon_preset.surface_for(String(mesh.name)).kind == ToonSurface.Kind.FACE:
			_faces.append(mesh)
	if skeleton != null and look.toon_preset != null and not look.toon_preset.head_bone.is_empty():
		_head = skeleton.find_bone(look.toon_preset.head_bone)
	if look.glow_strength > 0.0:
		_glow = ShaderMaterial.new()
		_glow.shader = GLOW_SHADER
		_glow.set_shader_parameter("glow_color", look.glow_color)
		_glow.set_shader_parameter("glow_strength", look.glow_strength)
		_glow.set_shader_parameter("glow_narrowness", look.glow_narrowness)
		_glow.set_shader_parameter("dissolve_edge_width", look.edge_width)
		_glow.set_shader_parameter("dissolve_cell", look.edge_cell)
		_put_glow_on()


## The toon materials are shared by all who wear the preset. The dissolve writes its colours into them, so these are copies.
func _own_materials(mesh: MeshInstance3D) -> void:
	for i in mesh.mesh.get_surface_count() if mesh.mesh != null else 0:
		var shared := mesh.get_surface_override_material(i)
		if shared == null:
			continue
		var own := shared.duplicate() as Material
		if shared.next_pass != null:
			own.next_pass = shared.next_pass.duplicate()
		mesh.set_surface_override_material(i, own)


func _put_glow_on() -> void:
	for mesh in _meshes:
		mesh.material_overlay = _glow


## The full name of `short`, or empty when the model has no such clip.
func clip_named(short: StringName) -> StringName:
	return ClipWords.full_name(short, _names)


func length_of(clip: StringName) -> float:
	return anim.get_animation(clip_named(clip)).length


func loops(clip: StringName) -> bool:
	return anim.get_animation(clip_named(clip)).loop_mode != Animation.LOOP_NONE


## One frame of the body: `delta` seconds further into `clip`, or at second `at` of it. A new clip is mixed in over `blend`
## seconds. With a `delta` of 0 it holds its pose. An unknown clip keeps the one that runs.
func show_clip(clip: StringName, delta: float, blend: float, at := -1.0) -> void:
	var full := clip_named(clip)
	if anim != null and not full.is_empty():
		var fresh := full != _clip
		if fresh:
			anim.play(full, blend if not _clip.is_empty() else 0.0)
			_clip = full
		var length := anim.get_animation(full).length
		if at >= 0.0:
			var second := clampf(at, 0.0, length - LAST)
			var step := minf(delta, second)
			anim.seek(second - step, false)  # and the step itself, so that the mixing goes on
			anim.advance(step)
		elif not loops(full) and anim.current_animation_position + delta > length - LAST:
			anim.seek(length - LAST, false)
			anim.advance(0.0)
		else:
			anim.advance(delta)
	_shade_face()


## Starts `clip` over when it runs already.
func start_over(clip: StringName) -> void:
	if clip_named(clip) == _clip:
		_clip = &""


func set_gone(amount: float) -> void:
	gone = clampf(amount, 0.0, 1.0)
	visible = gone < 1.0
	if gone > 0.0 and not _dissolving:
		_dissolving = true
		_dissolve.begin(_meshes, look.edge_color, look.edge_width, look.edge_cell)
		if _glow != null:
			_put_glow_on()  # begin() takes overlays off, ours has the same holes
	if _dissolving:
		_dissolve.set_amount(gone)
	if gone <= 0.0 and _dissolving:
		_dissolving = false
		_dissolve.restore()


## The painted shadow of the face follows the head (toon_face.gdshader).
func _shade_face() -> void:
	if _faces.is_empty() or not is_inside_tree():
		return
	var preset := look.toon_preset
	var basis := _model.global_transform.basis.orthonormalized()
	var head: Array[Vector3] = [(basis * Vector3.BACK).normalized(), (basis * Vector3.LEFT).normalized()]
	if _head >= 0:
		head = ToonLook.head_vectors(skeleton, _head, preset.head_forward_axis, preset.head_right_axis)
	for mesh in _faces:
		mesh.set_instance_shader_parameter("head_forward", head[0])
		mesh.set_instance_shader_parameter("head_right", head[1])
