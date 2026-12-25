class_name GlassShatter
extends CanvasLayer
## The way into a battle: `hold` freezes the last picture of the screen in front of everything (so the
## arena loads behind it), `shatter` cracks it and lets the pieces fall off the arena. The look is
## glass_shatter.gdshader, the numbers are TransitionsConfig's.

const SHADER := preload("res://game/battle/glass_shatter.gdshader")
const LAYER := 128  # in front of the shader warm-up's black cover (127)  # tune-ok
const BLANK := 0.04  # a picture with nothing brighter than this is an empty screen, or a menu faded to dark  # tune-ok
const BLANK_SAMPLES := 24  # the picture is shrunk to this many pixels a side to look for light  # tune-ok
const GLOW_PIXELS := 128  # size of the plain glass picture  # tune-ok
const WEB_REACH := 1.25  # the web's last ring lies this far past the furthest corner  # tune-ok

var _pane: MeshInstance2D
var _material: ShaderMaterial
var _look: TransitionsConfig
var _tween: Tween


func _init() -> void:
	layer = LAYER
	visible = false


## True from `hold` until the last piece is gone.
func is_up() -> bool:
	return visible


## Freezes the screen as it was last drawn.
func hold(look: TransitionsConfig) -> void:
	_look = look
	var area := get_viewport().get_visible_rect().size
	var impact := area * look.glass_impact
	if _pane == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		_pane = MeshInstance2D.new()
		_pane.material = _material
		add_child(_pane)
	_pane.mesh = pane_mesh(pieces(area, impact, look), look.glass_seed)
	var picture := _last_picture()
	_material.set_shader_parameter(&"picture", ImageTexture.create_from_image(picture) if picture != null else _plain_glass())
	_material.set_shader_parameter(&"area", area)
	_material.set_shader_parameter(&"impact", impact)
	_material.set_shader_parameter(&"fall_seconds", look.fall_seconds)
	_material.set_shader_parameter(&"stagger", look.fall_stagger)
	_material.set_shader_parameter(&"burst", look.fall_burst)
	_material.set_shader_parameter(&"gravity", look.fall_gravity)
	_material.set_shader_parameter(&"turns", look.fall_turns)
	_material.set_shader_parameter(&"depth", look.fall_depth)
	_material.set_shader_parameter(&"edge_color", look.glass_edge_color)
	_material.set_shader_parameter(&"edge_width", look.glass_edge_width)
	_material.set_shader_parameter(&"shine_color", look.glass_shine_color)
	_set_crack(0.0)
	_set_fall(0.0)
	visible = true


## Cracks the held picture and drops it. Returns the seconds until the pieces let go (0 = nothing held).
func shatter() -> float:
	if not visible:
		return 0.0
	var wait := _look.crack_seconds + _look.hold_seconds
	_tween = create_tween()
	AudioHub.play(get_tree(), _look.crack_sound)
	_tween.tween_method(_set_crack, 0.0, 1.0, _look.crack_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_interval(_look.hold_seconds)
	_tween.tween_callback(func() -> void: AudioHub.play(get_tree(), _look.shatter_sound))
	_tween.tween_method(_set_fall, 0.0, _look.fall_seconds, _look.fall_seconds)
	_tween.tween_callback(finish)
	return wait


## Takes the glass away at once.
func finish() -> void:
	if _tween != null:
		_tween.kill()
	visible = false
	if _pane != null:
		_pane.mesh = null
		_material.set_shader_parameter(&"picture", null)


func _set_crack(share: float) -> void:
	_material.set_shader_parameter(&"crack", share)


func _set_fall(seconds: float) -> void:
	_material.set_shader_parameter(&"fall", seconds)


## What the player saw last: the menu, or the battle that is starting again. Null when there is nothing
## to break (no display, or a screen that has not drawn anything yet).
func _last_picture() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var image := get_viewport().get_texture().get_image()
	return null if is_blank(image) else image


static func is_blank(image: Image) -> bool:
	if image == null or image.is_empty():
		return true
	var small := image.duplicate() as Image
	small.resize(BLANK_SAMPLES, BLANK_SAMPLES, Image.INTERPOLATE_TRILINEAR)
	for y in BLANK_SAMPLES:
		for x in BLANK_SAMPLES:
			if small.get_pixel(x, y).get_luminance() > BLANK:
				return false
	return true


func _plain_glass() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, _look.glass_glow_color)
	gradient.set_color(1, _look.glass_color)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = _look.glass_impact
	texture.fill_to = Vector2.ONE
	texture.width = GLOW_PIXELS
	texture.height = GLOW_PIXELS
	return texture


## Cuts the screen into a web of pieces round the impact. Together they cover it exactly once.
static func pieces(area: Vector2, impact: Vector2, look: TransitionsConfig) -> Array[PackedVector2Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = look.glass_seed
	var reach := maxf(impact.x, area.x - impact.x)
	reach = Vector2(reach, maxf(impact.y, area.y - impact.y)).length() * WEB_REACH
	var step := TAU / look.glass_spokes
	var web: Array[PackedVector2Array] = []
	for ring in look.glass_rings:
		var points := PackedVector2Array()
		for spoke in look.glass_spokes:
			var wobble := rng.randf_range(-look.glass_jitter, look.glass_jitter) / 2.0  # half a cell each way  # tune-ok
			var turn := rng.randf_range(-look.glass_jitter, look.glass_jitter) / 2.0  # tune-ok
			var far := ring + 1.0 + (wobble if ring < look.glass_rings - 1 else 0.0)
			var length := reach * pow(far / look.glass_rings, look.glass_ring_power)
			points.append(impact + Vector2.from_angle(step * (spoke + turn)) * length)
		web.append(points)
	var screen := PackedVector2Array([Vector2.ZERO, Vector2(area.x, 0.0), area, Vector2(0.0, area.y)])
	var out: Array[PackedVector2Array] = []
	for ring in look.glass_rings:
		for spoke in look.glass_spokes:
			var next := (spoke + 1) % look.glass_spokes
			var outer := web[ring]
			var cells: Array[PackedVector2Array] = []
			if ring == 0:
				cells.append(PackedVector2Array([impact, outer[spoke], outer[next]]))
			else:
				var inner := web[ring - 1]
				if rng.randf() < look.glass_split_share:
					cells.append(PackedVector2Array([inner[spoke], outer[spoke], outer[next]]))
					cells.append(PackedVector2Array([inner[spoke], outer[next], inner[next]]))
				else:
					cells.append(PackedVector2Array([inner[spoke], outer[spoke], outer[next], inner[next]]))
			for cell in cells:
				for part in Geometry2D.intersect_polygons(cell, screen):
					if part.size() > 2:  # a piece has at least three corners  # tune-ok
						out.append(part)
	return out


## One mesh of all the pieces; what each vertex carries is written down in the shader.
static func pane_mesh(shards: Array[PackedVector2Array], rng_seed: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var places := PackedVector2Array()
	var middles := PackedVector2Array()
	var colors := PackedColorArray()
	for shard in shards:
		var middle := Vector2.ZERO
		for corner in shard:
			middle += corner / shard.size()
		var rim := Color(rng.randf(), rng.randf(), rng.randf(), 0.0)
		for i in shard.size():
			places.append_array([middle, shard[i], shard[(i + 1) % shard.size()]])
			middles.append_array([middle, middle, middle])
			colors.append_array([Color(rim, 1.0), rim, rim])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_TEX_UV] = middles
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
