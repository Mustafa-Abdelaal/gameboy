class_name FaceCutinPanel
extends CanvasLayer
## A live close-up of one fighter's face on a slanted panel: a second camera in the battle's own world,
## aimed at the head bone every frame. Slides in, holds, slides out and frees itself; the takeover frees
## it sooner when the move ends or is broken off. Numbers: FaceCutin. Presentation only.

const LAYER := 5  # beside the takeover's wipe, under the flash (6) and the name banner (7)  # tune-ok

var _hero: CombatantView
var _data: FaceCutin
var _camera: Camera3D
var _push := 0.0  # metres the camera has closed in


func show_face(hero: CombatantView, data: FaceCutin) -> void:
	_hero = hero
	_data = data
	layer = LAYER
	var viewport := SubViewport.new()
	viewport.size = Vector2i(data.size)
	viewport.world_3d = get_viewport().find_world_3d()
	viewport.msaa_3d = get_viewport().msaa_3d
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	_camera = Camera3D.new()
	_camera.fov = data.fov
	viewport.add_child(_camera)
	_camera.current = true
	_aim()

	var shape := PackedVector2Array([Vector2(data.slant, 0), Vector2(data.size.x, 0),
			Vector2(data.size.x - data.slant, data.size.y), Vector2(0, data.size.y)])
	var panel := Node2D.new()
	var rest := data.center - data.size * 0.5  # tune-ok
	panel.position = rest - Vector2(data.slide_distance, 0)
	panel.modulate.a = 0.0
	add_child(panel)
	var face := Polygon2D.new()
	face.polygon = shape
	face.uv = shape
	face.texture = viewport.get_texture()
	panel.add_child(face)
	var edge := Line2D.new()
	edge.points = shape
	edge.closed = true
	edge.width = data.edge_width
	edge.default_color = data.edge_color
	edge.joint_mode = Line2D.LINE_JOINT_SHARP
	panel.add_child(edge)

	var total := data.in_seconds + data.hold_seconds + data.out_seconds
	create_tween().tween_property(self, "_push", data.push_in, total).set_delay(data.delay)
	var t := create_tween()
	t.tween_interval(data.delay)
	t.tween_property(panel, "position", rest, data.in_seconds).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(panel, "modulate:a", 1.0, data.in_seconds)
	t.tween_interval(data.hold_seconds)
	t.tween_property(panel, "position", rest + Vector2(data.slide_distance, 0), data.out_seconds).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(panel, "modulate:a", 0.0, data.out_seconds)
	t.tween_callback(queue_free)


func _process(_delta: float) -> void:
	if is_instance_valid(_hero):
		_aim()


func _aim() -> void:
	var target := _hero.head_position(_hero.chest_position()) + Vector3.UP * _data.aim_height
	# Along the head's own forward, pitch too: a bowed head still shows its face.
	var forward := _hero.head_forward().normalized().rotated(Vector3.UP, deg_to_rad(_data.yaw_degrees))
	_camera.look_at_from_position(target + forward * (_data.distance - _push), target)
