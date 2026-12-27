class_name ThrownBlades
extends Node3D
## The attacker's swords in the air (ThrownBladesLook): the real weapon models fly their paths from the thrower to
## the enemy, spinning, each drawing its own afterimage. A scene an FxSchedule starts; it takes itself away with it.

@export var look: ThrownBladesLook

const BONE := &"Blade"

var _actor: Node3D
var _target: Node3D
var _t := 0.0
var _flying: Array[Dictionary] = []  # {words, body, weapon_at, look, fx}
var _sky: MeshInstance3D
var _from := Vector3.ZERO
var _ahead := Vector3.FORWARD
var _right := Vector3.RIGHT
var _far := 1.0


func set_fighter(actor: Node3D) -> void:
	_actor = actor


func set_target(target: Node3D) -> void:
	_target = target


func _ready() -> void:
	process_priority = 102  # before the ribbons it feeds  # tune-ok
	if look == null or not is_instance_valid(_actor) or not is_instance_valid(_target):
		set_process(false)
		return
	_from = _actor.global_position
	var way := _target.global_position - _from
	way.y = 0.0
	_far = way.length()
	_ahead = way.normalized()
	_right = _ahead.cross(Vector3.UP)
	if look.sky_shader != null and look.sky_seconds.y > look.sky_seconds.x:
		_make_sky()
	_show_sky()


func _process(delta: float) -> void:
	_t += delta
	_show_sky()
	for words in look.blades:
		if words.keys.size() < 2:  # tune-ok
			continue
		var found := -1
		for i in _flying.size():
			if _flying[i]["words"] == words:
				found = i
		var on := _t >= words.keys[0].x and _t < words.keys[words.keys.size() - 1].x
		if on and found < 0:
			_throw(words)
		elif found >= 0:
			_move(_flying[found])


func _throw(words: ThrownBlade) -> void:
	var body := Skeleton3D.new()
	body.add_bone(BONE)
	var hand := BoneAttachment3D.new()
	var weapon := words.weapon.instantiate() as Node3D
	var middle := _middle(weapon)
	weapon.transform = Transform3D(Basis.from_scale(Vector3.ONE * words.scale), -middle * words.scale)
	hand.add_child(weapon)
	body.add_child(hand)
	body.top_level = true
	add_child(body)
	hand.bone_name = BONE
	var item := {"words": words, "body": body, "from": words.keys[0].x}
	_flying.append(item)
	_move(item)
	var fx := SceneFx.new()
	fx.look = _trail(words)
	fx.palette = look.palette
	fx.process_priority = process_priority + 1
	fx.floor_y = _from.y
	fx.blade = _hold(body, weapon, words.scale, middle)
	add_child(fx)


## The blade's two ends in the bone's space: its middle, where it turns, and its far end.
func _hold(body: Skeleton3D, weapon: Node3D, size: float, middle: Vector3) -> BladeHold:
	var hold := BladeHold.new()
	hold.skeleton = body
	hold.bone = 0
	var box := _box(weapon)
	var axis := box.size.max_axis_index()
	var tip := box.get_center()
	tip[axis] = box.end[axis] if absf(box.end[axis]) > absf(box.position[axis]) else box.position[axis]
	hold.grip = Vector3.ZERO
	hold.tip = (tip - middle) * size
	return hold


func _middle(weapon: Node3D) -> Vector3:
	return _box(weapon).get_center()


## The weapon's meshes together, in the weapon scene's own space.
func _box(weapon: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mesh: MeshInstance3D in weapon.find_children("*", "MeshInstance3D", true, false):
		var at := mesh.transform
		var up := mesh.get_parent()
		while up != weapon and up is Node3D:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		var box := at * mesh.mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


## The afterimage look, its layers living as long as this sword flies.
func _trail(words: ThrownBlade) -> SceneFxLook:
	var flight: float = words.keys[words.keys.size() - 1].x - words.keys[0].x
	var out := look.afterimage.duplicate() as SceneFxLook
	var layers: Array[SceneFxLayer] = []
	for layer in look.afterimage.layers:
		var copy := layer.duplicate() as SceneFxRampLayer
		copy.life = flight - copy.delay
		copy.trail_seconds *= look.trail_scale
		layers.append(copy)
	out.layers = layers
	return out


func _move(item: Dictionary) -> void:
	var words: ThrownBlade = item["words"]
	var body: Skeleton3D = item["body"]
	var last := words.keys.size() - 1
	var t := minf(_t, words.keys[last].x)
	var i := 0
	while i < last - 1 and t >= words.keys[i + 1].x:
		i += 1
	var a := words.keys[i]
	var b := words.keys[i + 1]
	var pre := words.keys[maxi(i - 1, 0)]
	var post := words.keys[mini(i + 2, last)]  # tune-ok
	var at := _point(a).cubic_interpolate_in_time(_point(b), _point(pre), _point(post),
			clampf((t - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0), b.x - a.x, pre.x - a.x, post.x - a.x)  # tune-ok
	# The sword lies in the disc it spins in; the disc faces back along the throw, then is turned by `disc_degrees`.
	var face := Basis.looking_at(_ahead)
	var disc := face * Basis.from_euler(words.disc_degrees * (PI / 180.0))  # tune-ok
	var spin := Basis(Vector3.BACK, TAU * words.spin_turns * (_t - item["from"]))
	body.global_position = at
	body.set_bone_pose_rotation(0, (disc * spin).get_rotation_quaternion())
	body.visible = _t < words.keys[last].x


func _point(key: Vector4) -> Vector3:
	return _from + _ahead * key.y * _far + _right * key.z + Vector3.UP * key.w


func _make_sky() -> void:
	var ball := SphereMesh.new()
	ball.radius = look.sky_radius
	ball.height = look.sky_radius * 2.0  # tune-ok
	var paint := ShaderMaterial.new()
	paint.shader = look.sky_shader
	paint.render_priority = Material.RENDER_PRIORITY_MIN
	paint.set_shader_parameter(&"top_color", look.sky_top)
	paint.set_shader_parameter(&"low_color", look.sky_low)
	paint.set_shader_parameter(&"floor_color", look.sky_floor)
	paint.set_shader_parameter(&"stars", look.sky_stars)
	_sky = MeshInstance3D.new()
	_sky.mesh = ball
	_sky.material_override = paint
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.top_level = true
	add_child(_sky)
	_sky.global_position = _from


func _show_sky() -> void:
	if _sky == null:
		return
	_sky.visible = _t >= look.sky_seconds.x and _t < look.sky_seconds.y
	var left := (look.sky_seconds.y - _t) / maxf(look.sky_fade, 0.001)  # tune-ok
	(_sky.material_override as ShaderMaterial).set_shader_parameter(&"alpha", clampf(left, 0.0, 1.0))
