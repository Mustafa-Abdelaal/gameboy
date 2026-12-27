extends MeshInstance3D
## A soft light behind a dark model, so its shape reads against the arena. Numbers come from the skin.


static func create(color: Color, size: Vector2, height: float, depth: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/battle/back_glow.gdshader")
	material.set_shader_parameter("glow_color", color)
	material.set_shader_parameter("depth", depth)
	var glow := MeshInstance3D.new()
	glow.name = "BackGlow"
	glow.mesh = quad
	glow.material_override = material
	glow.position = Vector3.UP * height
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.extra_cull_margin = maxf(size.x, size.y) + depth
	return glow
