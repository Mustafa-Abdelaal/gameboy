extends SceneTree
## B11 test T1, picture part: draws the missile paths that itano_paths.py wrote, seen through the
## same camera, and saves PNG files. Scratch only: needs no project, changes nothing.
## Usage: xvfb-run -a godot --rendering-driver opengl3 --script itano_render.gd -- <paths.json> <out_dir>

var _data: Dictionary
var _out := ""
var _jobs: Array = []   # [variant, frame or -1 for the whole path, file name]
var _wait := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_data = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	_out = args[1]
	for v in ["A_straight_even", "B_straight_ease_in", "C_itano_full", "E_curves_even", "F_curves_ease_in"]:
		_jobs.append([v, -1, "%s_all.png" % v])
		_jobs.append([v, 20, "%s_f20.png" % v])
	root.size = Vector2i(1280, 720)
	var cam := Camera3D.new()
	cam.fov = float(_data["fov"])
	root.add_child(cam)
	cam.look_at_from_position(_v(_data["camera_position"]), _v(_data["camera_look"]), Vector3.UP)
	cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(3.0))  # the shot's roll, clockwise on screen
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.82, 0.84, 0.88)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.8)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	root.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_mesh.mesh = pm
	floor_mesh.material_override = _flat(Color(0.55, 0.57, 0.6))
	root.add_child(floor_mesh)
	for p in [[-3.3, 0.0, -0.3], [6.6, 0.0, -6.2], [9.9, 0.0, -5.4], [3.3, 0.0, -7.0]]:
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.4
		cap.height = 1.8
		body.mesh = cap
		body.material_override = _flat(Color(0.25, 0.3, 0.45))
		body.position = Vector3(p[0], 0.9, p[2])
		root.add_child(body)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			var job: Array = _jobs.pop_front()
			root.get_texture().get_image().save_png(_out.path_join(job[2]))
			print("saved ", job[2])
		return false
	if _jobs.is_empty():
		return true
	_draw(_jobs[0][0], _jobs[0][1])
	_wait = 3
	return false


func _draw(variant: String, frame: int) -> void:
	for n in root.get_children():
		if n.has_meta("trail"):
			n.queue_free()
	var cam_pos := _v(_data["camera_position"])
	var paths: Array = _data["variants"][variant]["paths"]
	for path: Array in paths:
		var last: int = path.size() - 1 if frame < 0 else mini(frame, path.size() - 1)
		var first: int = 0 if frame < 0 else maxi(0, last - 12)   # a 12-frame smoke tail on a snapshot
		var im := ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in range(first, last + 1):
			var p := _v(path[i])
			var nxt := _v(path[mini(i + 1, path.size() - 1)])
			var prv := _v(path[maxi(i - 1, 0)])
			var tangent := (nxt - prv).normalized()
			var side := tangent.cross((cam_pos - p).normalized()).normalized()
			var w := 0.07 * (float(i - first + 1) / float(last - first + 1) if frame >= 0 else 1.0)
			im.surface_add_vertex(p + side * w)
			im.surface_add_vertex(p - side * w)
		im.surface_end()
		var mi := MeshInstance3D.new()
		mi.mesh = im
		mi.material_override = _flat(Color(0.95, 0.95, 0.95) if frame >= 0 else Color(0.9, 0.35, 0.1))
		mi.set_meta("trail", true)
		root.add_child(mi)
		# one dot per frame, so the spacing shows (whole-path pictures only)
		if frame < 0:
			for i in range(0, path.size()):
				var dot := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.06
				sm.height = 0.12
				dot.mesh = sm
				dot.material_override = _flat(Color(0.1, 0.1, 0.1))
				dot.position = _v(path[i])
				dot.set_meta("trail", true)
				root.add_child(dot)
		else:
			var head := MeshInstance3D.new()
			var hs := SphereMesh.new()
			hs.radius = 0.12
			hs.height = 0.24
			head.mesh = hs
			head.material_override = _flat(Color(1.0, 0.85, 0.2))
			head.position = _v(path[last])
			head.set_meta("trail", true)
			root.add_child(head)


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
