extends Node2D
# F04 scratch test: draws a stand-in battle picture, then plays one screen effect chosen by --fx=<name>.
var fx := "lines"
var rect: ColorRect
var mat := ShaderMaterial.new()
var f := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fx="): fx = a.substr(5)
	var bg := ColorRect.new(); bg.color = Color(0.18, 0.2, 0.3); bg.size = Vector2(640, 360); add_child(bg)
	var floor := ColorRect.new(); floor.color = Color(0.35, 0.3, 0.28); floor.position = Vector2(0, 240); floor.size = Vector2(640, 120); add_child(floor)
	for i in 3:
		var body := ColorRect.new(); body.color = [Color(0.9, 0.8, 0.7), Color(0.8, 0.2, 0.25), Color(0.3, 0.5, 0.9)][i]
		body.position = Vector2(120 + i * 180, 120); body.size = Vector2(60, 140); add_child(body)
	var layer := CanvasLayer.new(); layer.layer = 3; add_child(layer)
	rect = ColorRect.new(); rect.set_anchors_preset(Control.PRESET_FULL_RECT); rect.size = Vector2(640, 360); layer.add_child(rect)
	if fx == "lines" or fx == "ult_lines":
		mat.shader = load("res://vfx_overlay.gdshader")
		mat.set_shader_parameter("center", Vector2(0.62, 0.5))
		mat.set_shader_parameter("dim_color", Color(0, 0, 0, 0) if fx == "lines" else Color(0.02, 0.02, 0.08, 0.72))
		mat.set_shader_parameter("line_count", 70.0 if fx == "lines" else 80.0)
		mat.set_shader_parameter("line_alpha", 0.3 if fx == "lines" else 0.5)
		mat.set_shader_parameter("spot_radius", 0.2); mat.set_shader_parameter("spot_soft", 0.3)
	else:
		mat.shader = load("res://f04_screen.gdshader")
	rect.material = mat

func _process(_d: float) -> void:
	var t := f / 60.0
	if fx == "lines":  # the game's hit-line pulse: amount 1 -> 0 over 0.18 s, ease in
		var k: float = clamp(t / 0.18, 0.0, 1.0)
		mat.set_shader_parameter("amount", 1.0 - k * k); mat.set_shader_parameter("t", t)
	elif fx == "ult_lines":  # the ultimate overlay easing in over 0.22 s (expo out), t only moves while it eases
		var k2: float = clamp(t / 0.22, 0.0, 1.0)
		mat.set_shader_parameter("amount", 1.0 - pow(2.0, -10.0 * k2)); mat.set_shader_parameter("t", min(t, 0.22))
	else:
		preload("res://f04.gd").drive(mat, fx, f)
	f += 1
	if f > 40: get_tree().quit()
