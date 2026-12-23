extends Node2D
# Two full-screen inverting rects. --same: both in one CanvasLayer (else one layer each).
# --copy: a BackBufferCopy (whole viewport) before the second rect.
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var bg := ColorRect.new(); bg.color = Color(0.8, 0.2, 0.1); bg.size = Vector2(640, 360); add_child(bg)
	var first := CanvasLayer.new(); first.layer = 3; add_child(first)
	for i in 2:
		var layer := first
		if i == 1 and not "--same" in args:
			layer = CanvasLayer.new(); layer.layer = 4; add_child(layer)
		if i == 1 and "--copy" in args:
			var bbc := BackBufferCopy.new(); bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT; layer.add_child(bbc)
		var r := ColorRect.new(); r.size = Vector2(640, 360)
		var m := ShaderMaterial.new(); m.shader = load("res://inv.gdshader"); r.material = m; layer.add_child(r)
