class_name MenuPlace
extends CanvasLayer
## The place behind the main menu, team select and the Collection: sky, misty floor, horizon, and the heroes
## standing in it. One lives on the root window and is reused. A screen takes it with claim(); heroes stay
## while the screens change and the camera moves (go_to). A new hero arrives as a figure of light. rest()
## stops the drawing and lets go of the heroes. Numbers: content/ui/menu_place.tres.

const NODE_NAME := "MenuPlace"
const ORPHAN_FRAMES := 3  # frames with no screen before it rests: the next screen claims sooner

## One of the places to stand.
class Stand:
	var pivot := Node3D.new()
	var shadow: MeshInstance3D
	var model: Node3D
	var key := ""
	var next: Dictionary = {}  # model, skin, key: comes when the old one is all light
	var light: StandardMaterial3D  # over every mesh while the figure is light
	var covered: Array = []  # [mesh, its own overlay]
	var going := false  # the old one is turning to light
	var share := 0.0  # how much of a figure of light, 1 = all
	var leaving := 0.0  # seconds until the one who was sent away is gone
	var leave_for := 1.0  # how long that takes
	var fade_for := 1.0  # how long the light takes to fall off
	var ring: Node3D  # the circle of an empty place


static var _instance: MenuPlace

var _config := MenuPlaceConfig.get_config()
var _container := SubViewportContainer.new()
var _viewport := SubViewport.new()
var _camera := Camera3D.new()
var _sky := MeshInstance3D.new()
var _ground := MeshInstance3D.new()
var _rim := DirectionalLight3D.new()
var _word := Label3D.new()  # the big faint word, behind the heroes (GhostWord feeds it)
var _word_owner: Node
var _stands: Array[Stand] = []
var _solo := -1  # only the hero on this place is drawn
var _pool_from := Vector3.ZERO  # the light on the floor goes with the camera
var _pool_to := Vector3.ZERO
var _screen: Node
var _orphaned := 0
var _awake := false
var _clock := 0.0
var _from := Vector4.ZERO  # camera: where it was, where it goes (x, y, z, degrees up)
var _to := Vector4.ZERO
var _moved := 1.0
var _move_time := 0.0
var _tint := Color.BLACK
var _tint_from := Color.BLACK
var _tint_to := Color.BLACK
var _tinted := 1.0
var _dim := 1.0
var _dim_to := 1.0
## Seconds the camera takes at the next claim; below 0 = the usual time (UiDrift sets it on the way back).
var next_time := -1.0


## The one place, made and put on the root window when there is none.
static func get_place(tree: SceneTree) -> MenuPlace:
	if not is_instance_valid(_instance) or _instance.is_queued_for_deletion():
		_instance = MenuPlace.new()
		_instance.name = NODE_NAME
		tree.root.add_child.call_deferred(_instance)  # a screen's _ready cannot add to the root at once
	return _instance


## Rests the place, if there is one.
static func rest_in(_tree: SceneTree) -> void:
	if is_instance_valid(_instance):
		_instance.rest()


func _init() -> void:
	layer = -10  # tune-ok: under every screen
	process_mode = Node.PROCESS_MODE_ALWAYS
	_container.stretch = true
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_container)
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.gui_disable_input = true
	_container.add_child(_viewport)
	_build_world()
	var style := UiStyle.get_style()
	_tint = style.backdrop_tint
	_tint_to = _tint
	_paint()
	_sleep()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = _config.ambient_color
	env.ambient_light_energy = _config.ambient_energy
	var world := WorldEnvironment.new()
	world.environment = env
	_viewport.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = _config.key_rotation
	key.light_energy = _config.key_energy
	_viewport.add_child(key)
	_rim.rotation_degrees = _config.rim_rotation
	_rim.light_energy = _config.rim_energy
	_viewport.add_child(_rim)
	_camera.fov = _config.fov
	_viewport.add_child(_camera)
	_word.shaded = false
	_word.outline_size = 0
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_word.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_word.render_priority = Material.RENDER_PRIORITY_MIN + 3  # over sky, floor and shadows, under the heroes
	_word.visible = false
	_camera.add_child(_word)
	var ball := SphereMesh.new()
	ball.radius = _config.sky_metres
	ball.height = _config.sky_metres * 2.0  # tune-ok
	_shell(_sky, ball, BackdropPlayer.SKY, Material.RENDER_PRIORITY_MIN)
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * _config.sky_metres * 2.0  # tune-ok
	_shell(_ground, disc, BackdropPlayer.GROUND, Material.RENDER_PRIORITY_MIN + 1)
	var spot := _shadow_mesh()
	for at in _config.places:
		var stand := Stand.new()
		stand.pivot.position = at
		_viewport.add_child(stand.pivot)
		stand.shadow = MeshInstance3D.new()
		stand.shadow.mesh = spot
		stand.shadow.position = at + Vector3(0.0, 0.004, 0.0)  # tune-ok: just over the floor
		stand.shadow.visible = false
		_viewport.add_child(stand.shadow)
		stand.ring = _ring_node()
		stand.ring.position = at + Vector3(0.0, 0.008, 0.0)  # tune-ok: just over the shadow
		_viewport.add_child(stand.ring)
		_stands.append(stand)


## Sky or floor, built as a move's backdrop is (BackdropPlayer): drawn before everything else.
func _shell(node: MeshInstance3D, mesh: Mesh, shader: Shader, priority: int) -> void:
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = _config.sky_metres
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = priority
	node.material_override = material
	_viewport.add_child(node)


## The soft dark spot under a hero.
func _shadow_mesh() -> PlaneMesh:
	var fade := Gradient.new()
	fade.set_color(0, Color(0.0, 0.0, 0.0, _config.shadow_strength))
	fade.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)  # tune-ok: the middle
	picture.fill_to = Vector2(1.0, 0.5)  # tune-ok: its edge
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = picture
	material.render_priority = Material.RENDER_PRIORITY_MIN + 2
	var plane := PlaneMesh.new()
	plane.size = _config.shadow_size
	plane.material = material
	return plane


## The thin circle with a plus that marks an empty place.
func _ring_node() -> Node3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = _config.ring_color
	var torus := TorusMesh.new()
	torus.outer_radius = _config.ring_metres / 2.0  # tune-ok
	torus.inner_radius = torus.outer_radius - _config.ring_line_metres
	var out := Node3D.new()
	var meshes: Array[Mesh] = [torus]
	var arm := _config.ring_metres / 4.0  # tune-ok: the plus is half as wide as the circle
	for size: Vector3 in [Vector3(arm, 0.002, _config.ring_line_metres), Vector3(_config.ring_line_metres, 0.002, arm)]:
		var bar := BoxMesh.new()
		bar.size = size
		meshes.append(bar)
	for mesh in meshes:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(node)
	out.visible = false
	return out


func set_ring(place: int, on: bool) -> void:
	_stands[place].ring.visible = on


## Only the hero on `place` is drawn; -1 draws everyone.
func solo(place: int) -> void:
	_solo = place
	for i in _stands.size():
		var stand := _stands[i]
		stand.pivot.visible = place < 0 or i == place
		stand.shadow.visible = stand.pivot.visible and stand.model != null


## Where a point of the place is on the screen.
func screen_point(world: Vector3) -> Vector2:
	return _camera.unproject_position(world) if _camera.is_inside_tree() else Vector2.ZERO


## The hero on `place` lights up and gets their colours back in `time` seconds.
func flash(place: int, time: float) -> void:
	var stand := _stands[place]
	if stand.model == null or stand.going or stand.leaving > 0.0 or not SaveStore.flashes_on():
		return
	stand.fade_for = time
	stand.share = 1.0
	_cover(stand)


## `screen` shows the place from `spot`, looking at the hero's place. The camera moves there, or is there at
## once when the place was resting. When the screen leaves and no other claims it, the place rests.
func claim(screen: Node, spot: StringName, place: int) -> void:
	_screen = screen
	var ghost := screen.get_node_or_null("GhostWord") as GhostWord
	if ghost != null:
		ghost.place = self
	screen.tree_exited.connect(_left.bind(screen), CONNECT_ONE_SHOT)
	var time := next_time if next_time >= 0.0 else _config.go_time
	next_time = -1.0
	if not _awake:
		time = 0.0
		_awake = true
		visible = true
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		set_process(true)
	_dim = 1.0
	_dim_to = 1.0
	for i in _stands.size():
		if not _stands[i].pivot.visible:
			clear(i)  # out of sight on the screen before: must not pop back
		_stands[i].ring.visible = false
	solo(-1)
	_container.modulate = Color.WHITE
	go_to(spot, place, time)


func go_to(spot: StringName, place: int, time := -1.0) -> void:
	var seen: Vector4 = _config.spots[spot]
	var at := Vector3.ZERO
	if spot == &"line_up":  # from the middle of them all
		for point in _config.places:
			at += point / _config.places.size()
	else:
		at = _config.places[place]
	var goal := Vector4(at.x + seen.x, at.y + seen.y, at.z + seen.z, seen.w)
	_move_time = time if time >= 0.0 else _config.go_time
	_from = _to if _moved >= 1.0 else _camera_now()
	_to = goal
	_pool_from = _pool_to
	_pool_to = at
	if _move_time <= 0.0:
		_pool_from = at
	_moved = 0.0 if _move_time > 0.0 else 1.0
	_aim()


func camera_goal() -> Vector4:
	return _to


## The light on the sky and floor slowly takes this colour.
func set_tint(color: Color) -> void:
	_tint_from = _tint
	_tint_to = color
	_tinted = 0.0
	if not _awake:
		_tinted = 1.0
		_tint = color
		_paint()


## The hero id of who stands (or is about to stand) on `place`, or empty.
func standing(place: int) -> StringName:
	return StringName(_wanted_key(_stands[place]).get_slice("/", 0))


func holds(place: int, key: String) -> bool:
	return _wanted_key(_stands[place]) == key


## The model on the place now, or null.
func model_at(place: int) -> Node3D:
	return _stands[place].model


func _wanted_key(stand: Stand) -> String:
	return stand.next.get("key", stand.key)


## Puts `model` (from PreviewStage.prepare) on `place`; the place owns it from here. `key` is "hero/look":
## the one who already stands there is not put again. The hero before turns to light first and leaves in the
## frame the new one comes. With flashes off in Options they change places in one frame.
func put(place: int, model: Node3D, skin: SkinData, key: String) -> void:
	var stand := _stands[place]
	if stand.leaving > 0.0:
		clear(place)
	if _wanted_key(stand) == key:
		model.free()
		return
	_drop_next(stand)
	if stand.key == key:  # back to the one still there
		model.free()
		stand.going = false
		return
	var next := {"model": model, "skin": skin, "key": key}
	if stand.model == null or not SaveStore.flashes_on():
		_swap(stand, next)
		return
	model.visible = false  # waits in the tree, so nothing is left loose
	stand.pivot.add_child(model)
	stand.next = next
	stand.going = true
	_cover(stand)


func clear(place: int) -> void:
	var stand := _stands[place]
	_drop_next(stand)
	_uncover(stand)
	if stand.model != null:
		stand.pivot.remove_child(stand.model)
		stand.model.queue_free()
		stand.model = null
	stand.key = ""
	stand.going = false
	stand.share = 0.0
	stand.leaving = 0.0
	stand.shadow.visible = false
	for pair: Array in stand.covered:
		pair[0].transparency = 0.0


## The one on `place` turns to light and is gone after `time` seconds. With flashes off, at once.
func dismiss(place: int, time: float) -> void:
	var stand := _stands[place]
	_drop_next(stand)
	if stand.model == null or time <= 0.0 or not SaveStore.flashes_on():
		clear(place)
		return
	stand.going = false
	stand.share = 1.0
	_cover(stand)
	stand.key = ""
	stand.leaving = time
	stand.leave_for = time


func turn(place: int, degrees: float) -> void:
	_stands[place].pivot.rotation_degrees.y += degrees


## Writes `text` behind the heroes, `from` naming who asks. Its baseline starts at `at` on the screen, `scale`
## times the font's size, turned by `tilt` radians.
func write_word(from: Node, text: String, font: Font, font_size: int, at: Vector2, scale: float, tilt: float,
		color: Color) -> void:
	_word_owner = from
	var screen := _container.size
	var metres := 2.0 * _config.word_metres * tan(deg_to_rad(_config.fov) / 2.0) / maxf(screen.y, 1.0)  # tune-ok
	_word.text = text
	_word.font = font
	_word.font_size = font_size
	_word.pixel_size = metres * scale
	_word.offset = Vector2(0.0, -font.get_descent(font_size))
	_word.position = Vector3((at.x - screen.x / 2.0) * metres, (screen.y / 2.0 - at.y) * metres,  # tune-ok
			-_config.word_metres)
	_word.rotation = Vector3(0.0, 0.0, tilt)
	_word.modulate = color
	_word.visible = not text.is_empty() and color.a > 0.0


func erase_word(from: Node) -> void:
	if _word_owner == from:
		_word.visible = false


## The place steps back behind an open text (1 = as usual).
func dim(share: float) -> void:
	_dim_to = share


func is_resting() -> bool:
	return not _awake


## Hides it, stops its drawing and lets go of the heroes: a battle pays nothing for it.
func rest() -> void:
	if not _awake:
		return
	_sleep()


func _sleep() -> void:
	_awake = false
	_screen = null
	for i in _stands.size():
		clear(i)
	_word.visible = false
	visible = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_moved = 1.0
	set_process(false)


func _left(screen: Node) -> void:
	if _screen == screen:
		_screen = null
		_orphaned = 0


func _drop_next(stand: Stand) -> void:
	if not stand.next.is_empty():
		(stand.next["model"] as Node3D).free()
		stand.next = {}


func _swap(stand: Stand, next: Dictionary) -> void:
	_uncover(stand)
	if stand.model != null:
		stand.pivot.remove_child(stand.model)
		stand.model.queue_free()
	var model: Node3D = next["model"]
	var skin: SkinData = next["skin"]
	stand.model = model
	stand.key = next["key"]
	stand.next = {}
	stand.going = false
	stand.share = 0.0
	stand.pivot.rotation = Vector3.ZERO
	if model.get_parent() == null:
		stand.pivot.add_child(model)
	model.visible = true
	stand.shadow.visible = stand.pivot.visible
	PreviewStage.play_idle(model, skin)  # takes the pose at once: no stretched arms
	if not model.is_inside_tree():
		model.tree_entered.connect(PreviewStage.play_idle.bind(model, skin), CONNECT_ONE_SHOT)
	if SaveStore.flashes_on():
		stand.fade_for = _config.figure_fade_time
		stand.share = 1.0
		_cover(stand)


## Lays the light over every mesh, keeping what lay there.
func _cover(stand: Stand) -> void:
	if stand.light == null:
		stand.light = StandardMaterial3D.new()
		stand.light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stand.light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if stand.covered.is_empty():
		for node in stand.model.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			stand.covered.append([mesh, mesh.material_overlay])
			mesh.material_overlay = stand.light
	_shine(stand)


func _uncover(stand: Stand) -> void:
	for pair: Array in stand.covered:
		if is_instance_valid(pair[0]):
			(pair[0] as MeshInstance3D).material_overlay = pair[1]
	stand.covered = []


func _shine(stand: Stand) -> void:
	var color := _config.figure_color
	color.a = stand.share
	stand.light.albedo_color = color


func _process(delta: float) -> void:
	if not is_instance_valid(_screen):
		_orphaned += 1
		if _orphaned > ORPHAN_FRAMES:
			_sleep()
			return
	_clock += delta
	_moved = minf(_moved + delta / maxf(_move_time, delta), 1.0)
	_aim()
	if _tinted < 1.0:
		_tinted = minf(_tinted + delta / _config.tint_time, 1.0)
		_tint = _tint_from.lerp(_tint_to, _tinted)
	_paint()
	if _dim != _dim_to:
		_dim = move_toward(_dim, _dim_to, delta / UiStyle.get_style().hover_time)
		_container.modulate = Color(_dim, _dim, _dim)
	for stand in _stands:
		if stand.leaving > 0.0:
			_step_leaving(stand, delta)
		else:
			_step_figure(stand, delta)


func _step_leaving(stand: Stand, delta: float) -> void:
	stand.leaving -= delta
	if stand.leaving <= 0.0:
		clear(_stands.find(stand))
		return
	for pair: Array in stand.covered:
		(pair[0] as MeshInstance3D).transparency = 1.0 - stand.leaving / stand.leave_for


func _step_figure(stand: Stand, delta: float) -> void:
	if stand.model == null or (stand.covered.is_empty() and not stand.going):
		return
	if stand.going:
		stand.share = minf(stand.share + delta / _config.figure_up_time, 1.0)
		_shine(stand)
		if stand.share >= 1.0 and not stand.next.is_empty():
			_swap(stand, stand.next)
		return
	stand.share = maxf(stand.share - delta / stand.fade_for, 0.0)
	if stand.share <= 0.0:
		_uncover(stand)
		return
	var shown := stand.share
	stand.share = shown * shown  # ease-out: most of the light goes at first
	_shine(stand)
	stand.share = shown


func _camera_now() -> Vector4:
	var left := 1.0 - _moved
	return _from.lerp(_to, 1.0 - left * left * left)


func _aim() -> void:
	var now := _camera_now()
	var sway := sin(_clock * TAU / _config.drift_time) * _config.drift_metres
	_camera.position = Vector3(now.x + sway, now.y, now.z)
	_camera.rotation_degrees = Vector3(now.w, 0.0, 0.0)
	_sky.position = _camera.position
	_ground.position = Vector3(now.x, 0.0, now.z)


func _paint() -> void:
	var style := UiStyle.get_style()
	var horizon := _tint * _config.horizon_share
	horizon.a = 1.0
	_rim.light_color = _tint
	var sky := _sky.material_override as ShaderMaterial
	sky.set_shader_parameter(&"seconds", _clock)
	sky.set_shader_parameter(&"color_top", style.bg_top)
	sky.set_shader_parameter(&"color_middle", style.bg_top.lerp(horizon, _config.middle_share))
	sky.set_shader_parameter(&"color_horizon", horizon)
	sky.set_shader_parameter(&"stars", _config.stars)
	sky.set_shader_parameter(&"clouds", _config.clouds)
	sky.set_shader_parameter(&"star_size", _config.star_size)
	sky.set_shader_parameter(&"star_share", _config.star_share)
	sky.set_shader_parameter(&"star_vary", _config.star_vary)
	sky.set_shader_parameter(&"mist", _config.mist)
	sky.set_shader_parameter(&"mist_height", _config.mist_height)
	sky.set_shader_parameter(&"color_cloud", _config.cloud_color)
	sky.set_shader_parameter(&"color_light", _tint * _config.cloud_light_share)
	sky.set_shader_parameter(&"cloud_speed", _config.cloud_speed)
	sky.set_shader_parameter(&"cloud_size", _config.cloud_size)
	var ground := _ground.material_override as ShaderMaterial
	var pool := _tint * _config.pool_share
	pool.a = 1.0
	var left := 1.0 - _moved
	var behind := _pool_from.lerp(_pool_to, 1.0 - left * left * left) - Vector3(0.0, 0.0, _config.pool_behind)
	var floor_color := _config.floor_color + _tint * _config.floor_tint_share
	floor_color.a = 1.0
	ground.set_shader_parameter(&"color_ground", floor_color)
	ground.set_shader_parameter(&"far_from", _config.floor_fade_from)
	ground.set_shader_parameter(&"far_to", _config.floor_fade_to)
	ground.set_shader_parameter(&"color_far", horizon)
	ground.set_shader_parameter(&"color_pool", pool)
	ground.set_shader_parameter(&"pool_metres", _config.pool_metres)
	ground.set_shader_parameter(&"pool_centre", behind)
	ground.set_shader_parameter(&"grain", _config.floor_grain)
	ground.set_shader_parameter(&"far_metres", _config.sky_metres)


## The camera takes `spot` seen from `point` (the Collection's close look at a hand) instead of from a place.
func go_to_point(spot: StringName, point: Vector3, time: float) -> void:
	var seen: Vector4 = _config.spots[spot]
	_move_time = time
	_from = _to if _moved >= 1.0 else _camera_now()
	_to = Vector4(point.x + seen.x, point.y + seen.y, point.z + seen.z, seen.w)
	_moved = 0.0 if _move_time > 0.0 else 1.0
	_aim()


## Where the first of `bones` that the model on `place` has is now, or `fallback` from the place itself.
func bone_point(place: int, bones: Array[StringName], fallback: Vector3) -> Vector3:
	var model := _stands[place].model
	if model != null and model.is_inside_tree():
		var skeletons := model.find_children("*", "Skeleton3D", true, false)
		if not skeletons.is_empty():
			var skeleton := skeletons[0] as Skeleton3D
			for bone in bones:
				var at := skeleton.find_bone(bone)
				if at >= 0:
					return skeleton.global_transform * skeleton.get_bone_global_pose(at).origin
	return _config.places[place] + fallback


## Turns the figure on `place` to `degrees` (0 = facing front).
func face(place: int, degrees: float, time: float) -> void:
	var pivot := _stands[place].pivot
	if pivot.has_meta("turn") and pivot.get_meta("turn") != null:
		(pivot.get_meta("turn") as Tween).kill()
	if time <= 0.0 or not is_inside_tree():
		pivot.rotation_degrees.y = degrees
		return
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	pivot.set_meta("turn", tween)
	tween.tween_property(pivot, "rotation_degrees:y", degrees, time)


## Plays `clip` once on the figure on `place`, then its idle again. False when the model has no such clip.
func play_once(place: int, skin: SkinData, clip: StringName) -> bool:
	var model := _stands[place].model
	if model == null:
		return false
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null or clip == &"" or not player.has_animation(clip):
		return false
	player.get_animation(clip).loop_mode = Animation.LOOP_NONE
	player.stop()
	player.play(clip)
	for old in player.animation_finished.get_connections():
		if old["callable"].get_method() == &"_clip_over":
			player.animation_finished.disconnect(old["callable"])
	player.animation_finished.connect(_clip_over.bind(model, skin), CONNECT_ONE_SHOT)
	return true


func _clip_over(_clip: StringName, model: Node3D, skin: SkinData) -> void:
	PreviewStage.play_idle(model, skin)
