class_name TracedWeapons
extends Node3D
## The weapons a fighter makes out of magic ("Trace On"): lines of light draw the weapon from the grip to the tip, the weapon
## fills in behind them, and it can break into shards that turn to light. One weapon a hand, from the skin's TracedPair.
## Made by CombatantView with the first `blade` cue and moved by its clock, so a hit-stop holds everything. Nothing of
## it is there before that cue, and the skin's own `weapon_scene` is not touched.

enum Hand { RIGHT, LEFT }

## The names a `blade` cue takes: what happens, and to which hands.
const VERBS: Dictionary[StringName, Array] = {
	&"trace": [Hand.LEFT, Hand.RIGHT], &"trace_left": [Hand.LEFT], &"trace_right": [Hand.RIGHT],
	&"shatter": [Hand.LEFT, Hand.RIGHT], &"shatter_left": [Hand.LEFT], &"shatter_right": [Hand.RIGHT],
	&"leave": [Hand.LEFT, Hand.RIGHT], &"bare": [],
}
const BONES: Dictionary[Hand, Array] = {Hand.RIGHT: [&"RightHand", &"hand_r"], Hand.LEFT: [&"LeftHand", &"hand_l"]}
const BLADE_SHADER := preload("res://game/battle/traced_blade.gdshader")
const LINES_SHADER := preload("res://game/battle/traced_lines.gdshader")
const SHARDS_SHADER := preload("res://game/battle/traced_shards.gdshader")
const LINES_META := &"traced_lines"  # CombatantView.body_meshes() leaves these out: light is not a body


## One weapon in one hand.
class Blade:
	enum State { GONE, COMING, HELD, LEAVING }
	var state := State.GONE
	var holder: BoneAttachment3D
	var metal: Array[MeshInstance3D] = []
	var lines: Array[MeshInstance3D] = []
	var shards: Array[MeshInstance3D] = []  # a pool of one flight for each piece of metal: breaking again starts it over
	var t := 0.0
	var seconds := 0.0
	var shard_t := 0.0
	var shard_life := 0.0  # 0 = no shards in the air

	func is_there() -> bool:
		return state != State.GONE


var pair: TracedPair
var grip: GripHands  # null = the fingers are left alone
var bare := false  # a `bare` cue put the skin's own weapon away: empty open hands until `leave`, the end of the move or a reset
var other_weapon: Array[Hand] = []  # the hands that hold a weapon of the skin's own: they stay closed without a traced one

var _skeleton: Skeleton3D
var _blades: Dictionary[Hand, Blade] = {}


## Builds both weapons, unseen, on `skeleton`.
func setup(traced: TracedPair, skeleton: Skeleton3D) -> void:
	pair = traced
	_skeleton = skeleton
	_build(Hand.RIGHT, pair.right_weapon, pair.right_offset, pair.right_rotation_degrees)
	_build(Hand.LEFT, pair.left_weapon, pair.left_offset, pair.left_rotation_degrees)


## The weapon scene in `hand`, for a caller that places it itself; null when that hand has none.
func weapon_of(hand: Hand) -> Node3D:
	return _blades[hand].holder.get_child(0) as Node3D if _blades.has(hand) else null


## Takes the weapons off the body again (they hang on its skeleton, not under this node).
func remove() -> void:
	for blade: Blade in _blades.values():
		if is_instance_valid(blade.holder):
			blade.holder.queue_free()
	_blades.clear()


## Both weapons with all three looks showing, on no body (the shader warm-up).
static func sample(traced: TracedPair) -> TracedWeapons:
	var out := TracedWeapons.new()
	var bones := Skeleton3D.new()
	for hand: Hand in BONES:
		bones.add_bone(BONES[hand][0])
	out.add_child(bones)
	out.setup(traced, bones)
	for mesh: MeshInstance3D in out.find_children("*", "MeshInstance3D", true, false):
		mesh.top_level = false
		mesh.visible = true
	return out


## Runs one `blade` cue. `seconds` 0 = the look's own time. False when this body has no weapon for any hand it names.
func play(verb: StringName, seconds: float) -> bool:
	if verb == &"leave":  # both hands at once
		leave(seconds)
		return true
	if verb == &"bare":
		bare = true
		_close_hands()
		return true
	var found := false
	for hand: Hand in VERBS.get(verb, []):
		if not _blades.has(hand):
			continue
		found = true
		if verb.begins_with("trace"):
			trace(hand, seconds)
		else:
			shatter(hand, seconds)
	return found


## Draws the weapon of `hand` and fills it in. A weapon that is there already stays as it is.
func trace(hand: Hand, seconds := 0.0) -> void:
	var blade := _blades[hand]
	if blade.state == Blade.State.COMING or blade.state == Blade.State.HELD:
		return
	blade.state = Blade.State.COMING
	blade.t = 0.0
	blade.seconds = seconds if seconds > 0.0 else pair.look.trace_seconds
	_show(blade)
	_close_hands()


## Breaks the weapon of `hand` where it is. Does nothing when the hand is empty.
func shatter(hand: Hand, seconds := 0.0) -> void:
	var blade := _blades[hand]
	if not blade.is_there():
		return
	var hand_now := _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(blade.holder.bone_name))
	for i in blade.metal.size():
		var from_holder := blade.holder.global_transform.affine_inverse() * blade.metal[i].global_transform
		blade.shards[i].global_transform = hand_now * from_holder  # the attachment lags behind the pose until the frame ends
	blade.shard_t = 0.0
	blade.shard_life = seconds if seconds > 0.0 else pair.look.shatter_seconds
	blade.state = Blade.State.GONE
	_show(blade)
	_close_hands()


## The move is over: what is still held goes back into light. Shards in the air fly on.
func leave(seconds := 0.0) -> void:
	bare = false
	for blade: Blade in _blades.values():
		if blade.state == Blade.State.COMING or blade.state == Blade.State.HELD:
			blade.state = Blade.State.LEAVING
			blade.t = 0.0
			blade.seconds = seconds if seconds > 0.0 else pair.look.leave_seconds
	_close_hands()


## Everything gone at once (a teleport, a restart).
func reset() -> void:
	bare = false
	for blade: Blade in _blades.values():
		blade.state = Blade.State.GONE
		blade.shard_life = 0.0
		_show(blade)
	_close_hands()
	if grip != null:
		grip.snap()


## True while a weapon is in `hand`, also half made.
func holds(hand: Hand) -> bool:
	return _blades.has(hand) and _blades[hand].is_there()


func tick(step: float) -> void:
	for blade: Blade in _blades.values():
		if blade.is_there():
			blade.t += step
			if blade.state == Blade.State.COMING and blade.t >= blade.seconds:
				blade.state = Blade.State.HELD
				blade.t = 0.0
			elif blade.state == Blade.State.LEAVING and blade.t >= blade.seconds:
				blade.state = Blade.State.GONE
			_show(blade)
		if blade.shard_life > 0.0:
			blade.shard_t += step
			if blade.shard_t >= blade.shard_life:
				blade.shard_life = 0.0
			_show(blade)


## The hands closed now and how far: only one holding a weapon.
func _close_hands() -> void:
	if grip == null:
		return
	for hand: Hand in _blades:
		var state := _blades[hand].state
		grip.close(hand, (other_weapon.has(hand) and not bare) or state == Blade.State.COMING or state == Blade.State.HELD, pair.look.grip_seconds)


## Puts the state of one weapon into its meshes.
func _show(blade: Blade) -> void:
	var look := pair.look
	var filled := 0.0
	var drawn := 1.0
	var strength := 1.0
	match blade.state:
		Blade.State.COMING:
			var share := blade.t / maxf(blade.seconds, 0.001)  # tune-ok
			drawn = minf(share / look.lines_done, 1.0)
			filled = clampf((share - look.fill_starts) / (1.0 - look.fill_starts), 0.0, 1.0)
		Blade.State.HELD:
			filled = 1.0
			strength = maxf(1.0 - blade.t / look.lines_fade_seconds, 0.0)
		Blade.State.LEAVING:
			filled = 1.0 - clampf(blade.t / blade.seconds, 0.0, 1.0)
			strength = filled
	for metal in blade.metal:
		metal.visible = blade.is_there() and filled > 0.0
		metal.set_instance_shader_parameter(&"filled", filled)
	for lines in blade.lines:
		lines.visible = blade.is_there() and strength > 0.0
		lines.set_instance_shader_parameter(&"drawn", drawn)
		lines.set_instance_shader_parameter(&"strength", strength)
	for shards in blade.shards:
		shards.visible = blade.shard_life > 0.0
		shards.set_instance_shader_parameter(&"seconds", blade.shard_t)
		shards.set_instance_shader_parameter(&"life", maxf(blade.shard_life, 0.001))  # tune-ok


func _build(hand: Hand, scene: PackedScene, offset: Vector3, turn: Vector3) -> void:
	if scene == null:
		return
	var bone: StringName = &""
	for wanted: StringName in BONES[hand]:
		if bone == &"" and _skeleton.find_bone(wanted) >= 0:
			bone = wanted
	if bone == &"":
		return
	var blade := Blade.new()
	blade.holder = BoneAttachment3D.new()
	blade.holder.name = "Traced_" + bone
	blade.holder.bone_name = bone
	_skeleton.add_child(blade.holder)
	var weapon := scene.instantiate() as Node3D
	weapon.position = offset
	weapon.rotation_degrees = turn
	blade.holder.add_child(weapon)
	for metal: MeshInstance3D in weapon.find_children("*", "MeshInstance3D", true, false):
		if metal.mesh != null:
			_dress(blade, metal)
	_blades[hand] = blade
	_show(blade)


## Gives one mesh of the weapon the filling look, its lines and its shards.
func _dress(blade: Blade, metal: MeshInstance3D) -> void:
	var look := pair.look
	var box := metal.mesh.get_aabb()
	var picture: Texture2D = null
	var was := metal.get_active_material(0)
	if was is BaseMaterial3D:
		picture = (was as BaseMaterial3D).albedo_texture
	elif was is ShaderMaterial:  # a ToonWeapon scene wears toon materials
		picture = (was as ShaderMaterial).get_shader_parameter(&"base_tex") as Texture2D
	var body := _material(BLADE_SHADER, {"edge_color": look.edge_color, "edge_energy": look.edge_energy, "edge_length": look.edge_length,
			"low_end": box.position.y, "high_end": box.end.y, "albedo_tex": picture})
	if look.shade_color.a > 0.0:
		body.set_shader_parameter(&"shade_color", look.shade_color)
	for surface in metal.mesh.get_surface_count():
		metal.set_surface_override_material(surface, body)
	blade.metal.append(metal)
	var outline := TracedMeshes.lines(metal.mesh, look.fold_degrees)
	if outline != null:
		var lines := MeshInstance3D.new()
		lines.name = "Lines"
		lines.mesh = outline
		lines.set_meta(LINES_META, true)
		lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lines.extra_cull_margin = look.line_width
		lines.material_override = _material(LINES_SHADER, {"line_color": look.line_color, "energy": look.line_energy, "width": look.line_width,
				"low_end": box.position.y, "high_end": box.end.y})
		metal.add_sibling(lines)
		lines.transform = metal.transform
		blade.lines.append(lines)
	var shards := MeshInstance3D.new()
	shards.name = "Shards"
	shards.top_level = true  # they stay behind in the air when the fighter runs on
	shards.mesh = TracedMeshes.shards(metal.mesh, look.shard_size)
	shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shards.extra_cull_margin = look.shard_speed + look.shard_fall  # the shader moves them out of the mesh's own box
	shards.material_override = _material(SHARDS_SHADER, {"light_color": look.line_color, "energy": look.line_energy, "speed": look.shard_speed,
			"turns": look.shard_turns, "fall": look.shard_fall, "light_at": look.shard_light_at, "albedo_tex": picture})
	add_child(shards)
	blade.shards.append(shards)


static func _material(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = shader
	for key: String in values:
		if values[key] != null:
			out.set_shader_parameter(key, values[key])
	return out
