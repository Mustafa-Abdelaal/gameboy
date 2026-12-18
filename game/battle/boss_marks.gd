class_name BossMarks
extends RefCounted
## The shapes of the boss's marks, our own design: hooked blades curling inward. Used flat on the
## floor (under the marked hero, and under a boss in a later phase) and as a fang over the marked
## hero's head. Only drawing: sizes and colors come from the callers' data.

## How finely one blade's curve is cut (not a feel number).
const SEGMENTS := 10  # tune-ok


## A flat floor sigil of `blades` hooked blades, `diameter` metres across.
static func sigil(diameter: float, blades: int, color: Color) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var radius := diameter / 2.0  # tune-ok
	var span := TAU / maxi(blades, 1)
	for b in blades:
		var rows: Array[PackedVector3Array] = []
		for i in SEGMENTS + 1:
			var t := float(i) / SEGMENTS
			var angle := span * b + span * t * 0.85  # tune-ok
			var outer := radius * (1.0 - 0.45 * t * t)  # the tip curls inward  # tune-ok
			var inner := outer - radius * 0.26 * sin(PI * t)  # pointed at both ends  # tune-ok
			var dir := Vector3(cos(angle), 0.0, sin(angle))
			rows.append(PackedVector3Array([dir * outer, dir * inner]))
		for i in SEGMENTS:
			verts.append_array(PackedVector3Array([rows[i][0], rows[i + 1][0], rows[i + 1][1]]))
			verts.append_array(PackedVector3Array([rows[i][0], rows[i + 1][1], rows[i][1]]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = mat
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## Turns `node` about its up axis forever, one turn in `seconds` (0 or less = stands still).
static func spin(node: Node3D, seconds: float) -> void:
	if seconds > 0.0:
		node.create_tween().set_loops().tween_property(node, "rotation:y", TAU, seconds).from(0.0)


## The fang that hangs over the marked hero's head, with a word on top. Follows the hero on screen.
class Overhead extends Control:
	var _vfx: VfxConfig
	var _camera: Camera3D
	var _view: CombatantView
	var _age := 0.0

	func setup(vfx: VfxConfig, camera: Camera3D, view: CombatantView) -> void:
		_vfx = vfx
		_camera = camera
		_view = view
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_age += delta
		visible = is_instance_valid(_view) and _view.is_visible_in_tree()
		if not visible:
			return
		var beat := sin(_age * TAU / maxf(_vfx.telegraph_pulse_time, 0.01))  # tune-ok
		var at := _camera.unproject_position(_view.status_anchor())
		global_position = at - Vector2(0.0, _vfx.telegraph_mark_lift + _vfx.telegraph_mark_bob * beat)
		queue_redraw()

	## The tip of the fang is at (0, 0); it grows upward.
	func _draw() -> void:
		var s := _vfx.telegraph_mark_size
		var w := s.x
		var h := s.y
		var points := PackedVector2Array([
			Vector2(0, 0), Vector2(w * 0.16, -h * 0.55), Vector2(w * 0.5, -h), Vector2(w * 0.14, -h * 0.8),  # tune-ok
			Vector2(0, -h * 0.95), Vector2(-w * 0.14, -h * 0.8), Vector2(-w * 0.5, -h), Vector2(-w * 0.16, -h * 0.55),  # tune-ok
		])
		draw_colored_polygon(points, _vfx.telegraph_color)
		points.append(points[0])
		draw_polyline(points, Color.WHITE, 3.0, true)  # tune-ok
		var font := get_theme_default_font()
		var size_px := _vfx.telegraph_mark_font_size
		var text_width := font.get_string_size(_vfx.telegraph_mark_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		var base := Vector2(-text_width / 2.0, -h - size_px * 0.35)  # tune-ok
		draw_string_outline(font, base, _vfx.telegraph_mark_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 8, Color.BLACK)  # tune-ok
		draw_string(font, base, _vfx.telegraph_mark_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color.WHITE)  # tune-ok
