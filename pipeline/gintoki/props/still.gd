extends Control
## One still of the three props beside Gintoki, from the front and from the side, with close views of the small ones.
## Run: tools/screenshot.sh <out.png> res://pipeline/gintoki/props/still.tscn 20

const PROPS := "res://content/presentation/props/gintoki_%s.tscn"
const LIGHT := "res://content/lighting/dirt_duel.tres"


func _ready() -> void:
	var half := get_viewport_rect().size * 0.5
	ToonLook.set_light_globals(load(LIGHT))
	for side in 2:
		var turn := side * PI * 0.5
		var word := "side" if side == 1 else "front"
		var wide := _panel(Vector2(0, side * half.y), half, "from the %s, true size" % word)
		_gintoki(wide, Vector3(-1.1, 0, 0), turn * 0.0)
		_prop(wide, "scooter", Vector3(0.45, 0, 0), turn)
		_prop(wide, "parfait", Vector3(-0.55, 0.95, 0.2), turn)
		_prop(wide, "jump", Vector3(-1.55, 0.95, 0.25), turn)
		_camera(wide, Vector3(0, 1.05, 4.4), Vector3(0, 0.85, 0))
		var close := _panel(Vector2(half.x, side * half.y), half, "close, from the %s: parfait, Jump shut, Jump open" % word)
		_prop(close, "parfait", Vector3(-0.3, -0.06, 0), turn)
		_prop(close, "jump", Vector3(0.08 if side == 0 else 0.0, 0, 0), turn)
		var open := _prop(close, "jump", Vector3(0.33, 0, 0), turn)
		var anim: AnimationPlayer = open.get_node("AnimationPlayer")
		anim.play(&"open")
		anim.seek(1.0, true)
		anim.pause()
		_camera(close, Vector3(0, 0.12, 1.05), Vector3(0, 0, 0))


func _panel(at: Vector2, panel_size: Vector2, title: String) -> SubViewport:
	var box := SubViewportContainer.new()
	box.position = at
	box.size = panel_size
	box.stretch = true
	add_child(box)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	box.add_child(view)
	var label := Label.new()
	label.text = title
	label.position = at + Vector2(12, 8)
	add_child(label)
	var p: LightingPreset = load(LIGHT)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.47, 0.52)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = p.ambient_color
	env.environment.ambient_light_energy = p.ambient_energy
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.shadow_enabled = true
	view.add_child(sun)
	if at.x == 0.0:
		var ground := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(8, 5)
		ground.mesh = plane
		view.add_child(ground)
	return view


func _camera(view: SubViewport, from: Vector3, to: Vector3) -> void:
	var cam := Camera3D.new()
	cam.fov = 36.0
	view.add_child(cam)
	cam.look_at_from_position(from, to)


func _prop(view: SubViewport, name_of: String, at: Vector3, turn: float) -> Node3D:
	var node: Node3D = (load(PROPS % name_of) as PackedScene).instantiate()
	node.position = at
	node.rotation.y = turn
	view.add_child(node)
	return node


func _gintoki(view: SubViewport, at: Vector3, turn: float) -> void:
	var skin: SkinData = load("res://content/skins/gintoki_default.tres")
	var node: Node3D = load("res://assets/characters/gintoki/gintoki_model.tscn").instantiate()
	node.position = at
	node.rotation.y = turn
	view.add_child(node)
	ToonLook.apply(node.find_children("*", "MeshInstance3D", true, false), skin.toon_preset)
	var anim: AnimationPlayer = node.get_node("Wrap/Rig/AnimationPlayer")
	anim.play(&"imported/Mix_Idle")
	anim.seek(0.5, true)
	anim.pause()
