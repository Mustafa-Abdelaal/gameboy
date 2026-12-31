class_name PreviewStage
extends Node3D
## A small 3D set for showing one skin's model on its own: a model on a pivot, a fixed
## orthographic camera, a light and soft ambient light. Used by the icon tool (head and
## shoulders shot) and by the gallery (whole body, slowly turning). Put it inside a
## SubViewport that has transparent_bg on and its own world. It only reads the skin.

const IDLE_ALIASES: Array[StringName] = [&"Idle", &"Idle_Loop", &"Pistol_Idle"]
## Where the camera looks, as shares of the model's height. The head shot centres a little
## below the top of the head and sees about a third of the height.
const HEAD_CENTER_SHARE := 1.05
const HEAD_VIEW_SHARE := 0.38
const BODY_TOP_SHARE := 1.12
const BODY_VIEW_SHARE := 1.35  # tune-ok: look only (room below the feet for wings and tails)
const BODY_CENTER_SHARE := 0.42  # tune-ok: look only
## Head shot when the model has no skeleton: share of the box height below the top.
const BOX_HEAD_CENTER_FROM_TOP := 0.17
const BOX_HEAD_VIEW_SHARE := 0.36
const CAMERA_DISTANCE_SHARE := 4.0
## Degrees per second when the model turns slowly (gallery).
@export var turn_speed_degrees := 25.0

var has_model := false
## False when the look has no idle clip: the model then shows its rest pose, arms straight out.
var has_pose := false
## The head shot's frame; the icon tool tightens it for models whose arms stick out in the rest pose.
var head_center_share := HEAD_CENTER_SHARE
var head_view_share := HEAD_VIEW_SHARE
var _pivot: Node3D
var _spin := false
var _player: AnimationPlayer
var _cam: Camera3D
var _base_cam_size := 1.0
var _zoom := 1.0
var _current_clip: StringName = &""


## Builds the set. `head_shot` frames head and shoulders, else the whole body.
## `spin` turns the model slowly. Returns false (and shows nothing) when the skin has no model.
func setup(skin: SkinData, head_shot: bool, spin: bool, prepared: Node3D = null) -> bool:
	skin = skin.worn() if skin != null else null
	_spin = spin
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.9)  # tune-ok
	env.ambient_light_energy = 0.7  # tune-ok
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 25, 0)  # tune-ok
	light.light_energy = 1.1  # tune-ok
	add_child(light)
	_pivot = Node3D.new()
	add_child(_pivot)
	var model := prepared if prepared != null else prepare(skin)
	if model == null:
		return false
	_pivot.add_child(model)
	has_model = true
	_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var frame := _frame(model, head_shot)  # before the idle clip moves the bones
	has_pose = play_idle(model, skin)
	var side := 0.0
	if head_shot:  # the standing pose moves the head: the camera follows it
		var head: Variant = _posed_head(model)
		if head != null:
			side = head.x
			frame.x = head.y + frame.z * (head_center_share - 1.0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = frame.y
	var center_y := frame.x
	var height := frame.z
	cam.near = 0.05  # tune-ok
	cam.far = height * CAMERA_DISTANCE_SHARE * 3.0  # tune-ok
	add_child(cam)
	cam.position = Vector3(side, center_y, height * CAMERA_DISTANCE_SHARE)
	cam.current = true
	_cam = cam
	_base_cam_size = cam.size
	return true


func _process(delta: float) -> void:
	if _spin and _pivot != null:
		_pivot.rotation_degrees.y += turn_speed_degrees * delta


## Same colour tint as the battle gives models (skin colour, strength from the presentation config).
static func _tint(model: Node3D, skin: SkinData) -> void:
	if not skin.tint_model:
		return
	var config := load("res://content/presentation/battle_presentation.tres") as BattlePresentationConfig
	if config == null:
		return
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var mat := mesh.get_active_material(0)
		var tinted: StandardMaterial3D = mat.duplicate() if mat is StandardMaterial3D else StandardMaterial3D.new()
		tinted.albedo_color = tinted.albedo_color.lerp(skin.placeholder_color, config.model_tint_strength)
		mesh.material_override = tinted


## The model of `skin` with its shading on, for setup. The slow part of a stage: it may run in a
## background task, but only one at a time and never beside other ToonLook work.
static func prepare(skin: SkinData) -> Node3D:
	var model := _make_model(skin)
	if model == null:
		return null
	_tint(model, skin)
	if skin.toon_preset != null:  # the battle's shading, and with it the look's recolour
		ToonLook.apply(model.find_children("*", "MeshInstance3D", true, false), skin.toon_preset, skin.recolour)
	return model


static func _make_model(skin: SkinData) -> Node3D:
	if skin == null or skin.model_scene == null:
		return null
	var model := skin.model_scene.instantiate() as Node3D
	if model != null and skin.model_scale > 0.0:
		model.scale = Vector3.ONE * skin.model_scale
	return model


## What to frame, as Vector3(centre height, view height, scale reference). Uses the head
## bone of the rest pose when there is one (reliable), else the box around the meshes.
func _frame(model: Node3D, head_shot: bool) -> Vector3:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		var skeleton := skeletons[0] as Skeleton3D
		var bone := _head_bone(skeleton) if head_shot else skeleton.find_bone(&"Head")
		if bone >= 0:
			var head_y := (model.global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin.y
			head_y = (model.transform * Vector3(0, head_y, 0)).y
			if head_y > 0.0:
				if head_shot:
					return Vector3(head_y * head_center_share, head_y * head_view_share, head_y)
				var top := head_y * BODY_TOP_SHARE
				return Vector3(top * BODY_CENTER_SHARE, top * BODY_VIEW_SHARE, top)  # tune-ok
	var box := _bounds(model)
	var height := maxf(box.size.y, 0.01)
	if head_shot:
		return Vector3(box.end.y - height * BOX_HEAD_CENTER_FROM_TOP, height * BOX_HEAD_VIEW_SHARE, height)
	return Vector3(box.position.y + height * 0.5, height * BODY_VIEW_SHARE, height)  # tune-ok


## Where the head bone is in the pose the model has now, in the pivot's space; null without one.
func _posed_head(model: Node3D) -> Variant:
	for node in model.find_children("*", "Skeleton3D", true, false):
		var skeleton := node as Skeleton3D
		var bone := _head_bone(skeleton)
		if bone >= 0:
			var local := model.global_transform.affine_inverse() * skeleton.global_transform
			return model.transform * (local * skeleton.get_bone_global_pose(bone).origin)
	return null


## "Head", or the bone Star Rail's enemies call Head_M, or else the shortest name with "head" in it.
static func _head_bone(skeleton: Skeleton3D) -> int:
	for wanted: StringName in [&"Head", &"Head_M"]:
		if skeleton.find_bone(wanted) >= 0:
			return skeleton.find_bone(wanted)
	var best := -1
	for i in skeleton.get_bone_count():
		var bone_name := skeleton.get_bone_name(i)
		if bone_name.containsn("head") and (best < 0 or bone_name.length() < skeleton.get_bone_name(best).length()):
			best = i
	return best


## The box around all meshes of `model`, in the pivot's space (the pivot sits at the origin).
func _bounds(model: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var local := model.global_transform.affine_inverse() * mesh.global_transform
		var part: AABB = model.transform * (local * mesh.get_aabb())
		box = part if first else box.merge(part)
		first = false
	return box


## Starts the look's idle clip and takes its first pose at once; false when there is none. Also used by MenuPlace.
static func play_idle(model: Node3D, skin: SkinData) -> bool:
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		return false
	var names: Array[StringName] = [skin.anim_idle]
	names.append_array(IDLE_ALIASES)
	for clip in names:
		if clip != &"" and player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			player.play(clip)
			player.advance(0.0)  # take the pose now, or the first frame shows the arms stretched out
			return true
	return false


# --- Controls for the animation assign screen (spec 06). The gallery and icon tool never call these.

## Every clip the model's AnimationPlayer can play, as `library/clip` (or just `clip` for the default library).
func clip_names() -> Array[StringName]:
	var out: Array[StringName] = []
	if _player != null:
		for clip in _player.get_animation_list():
			out.append(clip)
	return out


func has_clip(clip_name: String) -> bool:
	return _player != null and _player.has_animation(clip_name)


## Plays one clip. Returns false when the model does not have it.
func play_clip(clip_name: String, loop: bool = true, speed: float = 1.0) -> bool:
	if not has_clip(clip_name):
		return false
	_current_clip = StringName(clip_name)
	_player.speed_scale = speed
	_player.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	_player.play(clip_name)
	return true


func pause() -> void:
	if _player != null:
		_player.pause()


## Continues a paused clip, or restarts the last one when it ran out.
func resume() -> void:
	if _player == null or _current_clip == &"":
		return
	if _player.current_animation == "":
		_player.play(_current_clip)
	else:
		_player.play()


func is_playing() -> bool:
	return _player != null and _player.is_playing()


func current_clip() -> StringName:
	return _current_clip


func set_speed(speed: float) -> void:
	if _player != null:
		_player.speed_scale = speed


func set_loop(loop: bool) -> void:
	if _player != null and _current_clip != &"":
		_player.get_animation(_current_clip).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE


## Turns the model by hand (mouse drag).
func turn_by(degrees: float) -> void:
	if _pivot != null:
		_pivot.rotation_degrees.y += degrees


## Zooms the orthographic camera; factor above 1 = closer. Clamped to `min_zoom`..`max_zoom`.
func zoom_by(factor: float, min_zoom: float = 0.4, max_zoom: float = 3.0) -> void:  # tune-ok
	if _cam == null:
		return
	_zoom = clampf(_zoom * factor, min_zoom, max_zoom)
	_cam.size = _base_cam_size / _zoom


## Moves the frame closer by `factor` and keeps its top edge, so the head stays in and the feet go out.
## `headroom` leaves that share of the frame free above.
func look_closer(factor: float, headroom := 0.0) -> void:
	if _cam == null or factor <= 0.0:
		return
	var size := _base_cam_size / factor
	_cam.position.y += (_base_cam_size - size) / 2.0 + size * headroom
	_base_cam_size = size
	_cam.size = size / _zoom
