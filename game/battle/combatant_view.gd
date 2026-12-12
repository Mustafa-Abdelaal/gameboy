class_name CombatantView
extends Node3D
## One unit on the battlefield, keyed by its Combatant.key. Shows the skin's
## model_scene when it has one, otherwise a capsule in the skin's
## placeholder_color with a small visor on the front so you can see which way
## it faces. Only visuals: it never reads or changes the battle rules.

signal clicked(view: CombatantView)

var key: String
var home_position: Vector3

var _config: BattlePresentationConfig
var _material: StandardMaterial3D
var _visor_material: StandardMaterial3D
var _ring_material: StandardMaterial3D
var _base_color: Color
var _tint_model := true
var _anim: AnimationPlayer
var _model: Node3D
var _skin: SkinData
var _clips := {}  # kind (idle, attack, ...) -> clip name that exists in the model
var _motion: PlaceholderMotion
var _muzzle: Marker3D
var _overlay: StandardMaterial3D
var _anchor_mult := 1.0  # the skin's body_scale: moves every height with the bigger body
var _overlay_base := Color(1, 1, 1, 0)  # the phase tint the hit flash fades back to
var _glow_light: OmniLight3D
var _wobble: Tween
## Set by the battle before setup(), for dust and similar bursts.
var fx: EffectsPlayer

## Clip names tried after the skin's own and the config's, per kind.
const CLIP_ALIASES := {
	&"idle": [&"Idle", &"Idle_Loop", &"Pistol_Idle"],
	&"attack": [&"Sword_Attack", &"Attack", &"Pistol_Shoot"],
	&"hit": [&"Hit_Chest", &"Hit"],
	&"defeat": [&"Death01", &"Death"],
	&"ultimate": [],
}

@onready var _body: Node3D = %Body
@onready var _ring: MeshInstance3D = %Ring
@onready var _pick_shape: CollisionShape3D = %PickShape
@onready var _pick_area: Area3D = %PickArea


func _ready() -> void:
	# Each view needs its own ring material, or all rings would share one color.
	_ring_material = (_ring.material_override as StandardMaterial3D).duplicate()
	_ring.material_override = _ring_material
	_pick_area.input_event.connect(_on_pick_input)
	set_ring(Color.TRANSPARENT)


## Builds the look for `unit`. Call once, after the view is in the tree.
## When the skin has a model_scene it replaces the capsule.
func setup(unit: Combatant, config: BattlePresentationConfig) -> void:
	key = unit.key
	name = unit.key
	_config = config
	var skin := unit.skin
	_skin = skin
	_base_color = skin.placeholder_color if skin != null else config.missing_skin_color
	_tint_model = skin == null or skin.tint_model
	if skin != null and skin.model_scene != null:
		_setup_model(skin.model_scene.instantiate())
	else:
		_build_capsule()
	var shape := CapsuleShape3D.new()
	shape.height = config.capsule_height
	shape.radius = config.capsule_radius
	_pick_shape.shape = shape
	_pick_shape.position.y = config.capsule_height / 2.0  # tune-ok
	if skin != null and skin.body_scale > 0.0 and not is_equal_approx(skin.body_scale, 1.0):  # tune-ok
		_anchor_mult = skin.body_scale
		if _model != null:
			_model.scale *= _anchor_mult  # not the body: the placeholder motion rewrites its scale
		else:
			_body.scale = Vector3.ONE * _anchor_mult
		_pick_area.scale = Vector3.ONE * _anchor_mult
		_ring.scale = Vector3.ONE * _anchor_mult


func _setup_model(model: Node3D) -> void:
	var own_scale := _skin.model_scale if _skin != null and _skin.model_scale > 0.0 else _config.model_scale
	model.scale = Vector3.ONE * own_scale
	model.rotation_degrees.y = _config.model_yaw_degrees
	_body.add_child(model)
	_model = model
	# Tint a private copy of each mesh's material so the shared import stays untouched.
	var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	if _tint_model:
		for mesh in meshes:
			var m := mesh as MeshInstance3D
			var mat := m.get_active_material(0)
			var tinted: StandardMaterial3D = mat.duplicate() if mat is StandardMaterial3D else StandardMaterial3D.new()
			tinted.albedo_color = tinted.albedo_color.lerp(_base_color, _config.model_tint_strength)
			m.material_override = tinted
	_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_attach_weapon(model)
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = Color(1, 1, 1, 0)
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = _overlay
	if _anim != null:
		_anim.playback_default_blend_time = _config.anim_blend
		for kind in [&"idle", &"attack", &"hit", &"defeat", &"ultimate"]:
			_clips[kind] = _resolve_clip(kind)
		if _clips[&"idle"] != &"":
			_anim.get_animation(_clips[&"idle"]).loop_mode = Animation.LOOP_LINEAR
		_play_idle()
	elif _skin != null and _skin.motion_style != null:
		_motion = PlaceholderMotion.new()
		add_child(_motion)
		_motion.setup(_body, _skin.motion_style)


## The first clip of `kind` the model really has: the skin's name, the
## config's name, then the known aliases. Empty when none fits.
func _resolve_clip(kind: StringName) -> StringName:
	var candidates: Array = []
	if _skin != null:
		candidates.append(_skin.get("anim_" + kind))
	candidates.append(_config.get("anim_" + kind))
	candidates.append_array(CLIP_ALIASES.get(kind, []))
	if kind == &"ultimate":
		candidates.append(_resolve_clip(&"attack"))
	for c in candidates:
		if c != null and StringName(c) != &"" and _anim.has_animation(StringName(c)):
			return StringName(c)
	return &""


## Puts the skin's weapons into the hands (bone attachments), if the model has the bones.
## The muzzle comes from the first held weapon that has a Marker3D named Muzzle.
func _attach_weapon(model: Node3D) -> void:
	if _skin == null:
		return
	var skeletons := model.find_children("*", "Skeleton3D", true, false)  # any node name
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	_hold(skeleton, _skin.weapon_scene, [&"hand_r", &"RightHand"], _skin.weapon_offset, _skin.weapon_rotation_degrees)
	_hold(skeleton, _skin.offhand_weapon_scene, [&"hand_l", &"LeftHand"], _skin.offhand_weapon_offset, _skin.offhand_weapon_rotation_degrees)


func _hold(skeleton: Skeleton3D, scene: PackedScene, bones: Array, offset: Vector3, rotation_deg: Vector3) -> void:
	if scene == null:
		return
	for bone in bones:
		if skeleton.find_bone(bone) < 0:
			continue
		var holder := BoneAttachment3D.new()
		holder.name = "Weapon_" + bone
		holder.bone_name = bone
		skeleton.add_child(holder)
		var weapon := scene.instantiate() as Node3D
		weapon.position = offset
		weapon.rotation_degrees = rotation_deg
		holder.add_child(weapon)
		if _muzzle == null:
			_muzzle = weapon.find_child("Muzzle", true, false) as Marker3D
		return


func _has_clip(kind: StringName) -> bool:
	return _anim != null and _clips.get(kind, &"") != &""


func _play_idle() -> void:
	if _has_clip(&"idle"):
		_anim.play(_clips[&"idle"])


## One-shot clip, then back to idle. No-op for capsules.
func _play_once(kind: StringName) -> void:
	if not _has_clip(kind):
		return
	_play_clip(_clips[kind])


func _play_clip(clip: StringName) -> void:
	_anim.stop()  # so a repeated shot starts the clip again
	_anim.play(clip)
	if _has_clip(&"idle"):
		_anim.queue(_clips[&"idle"])


## Plays the attack clip: the skin's own clip for this move and hit when it has
## one, else the plain attack (or ultimate) clip.
func play_attack(ultimate := false, move_id: StringName = &"", hit_index := 0) -> void:
	if _motion != null:
		_motion.attack()
	if _anim != null and _skin != null and move_id != &"":
		var own := _skin.move_clip(move_id, hit_index)
		if own != &"" and _anim.has_animation(own):
			_play_clip(own)
			return
	_play_once(&"ultimate" if ultimate else &"attack")


func play_hit() -> void:
	if _motion != null:
		_motion.hit()
	_play_once(&"hit")


## Where shots leave from: the weapon's Muzzle, else a spot in front of the chest.
func muzzle_position() -> Vector3:
	if _muzzle != null and is_instance_valid(_muzzle):
		return _muzzle.global_position
	return to_global(_config.fallback_muzzle * scale.y * _anchor_mult)


## The middle of the body, where hits land and shots aim.
func chest_position() -> Vector3:
	return global_position + Vector3.UP * _config.chest_height * scale.y * _anchor_mult


func _build_capsule() -> void:
	_material = StandardMaterial3D.new()
	_material.albedo_color = _base_color
	var capsule := MeshInstance3D.new()
	capsule.name = "Capsule"
	var mesh := CapsuleMesh.new()
	mesh.height = _config.capsule_height
	mesh.radius = _config.capsule_radius
	capsule.mesh = mesh
	capsule.material_override = _material
	capsule.position.y = _config.capsule_height / 2.0  # tune-ok
	_body.add_child(capsule)

	var visor := MeshInstance3D.new()
	visor.name = "Visor"
	var box := BoxMesh.new()
	box.size = _config.visor_size_shares * _config.capsule_radius
	visor.mesh = box
	_visor_material = StandardMaterial3D.new()
	_visor_material.albedo_color = _config.visor_color
	visor.material_override = _visor_material
	# Godot's "forward" is -Z, the side look_at() turns toward the target.
	visor.position = Vector3(0, _config.capsule_height * _config.visor_height_share, -_config.capsule_radius)
	_body.add_child(visor)


## Puts the view at its battle position, facing `look_target` (height ignored).
func place(at: Vector3, look_target: Vector3) -> void:
	home_position = at
	position = at
	look_at(Vector3(look_target.x, at.y, look_target.z), Vector3.UP)


## Sets the size of the whole view (back-row heroes are a little smaller).
func set_size_factor(factor: float) -> void:
	scale = Vector3.ONE * factor


## Moves to a new battle position (a swap or a replacement): the new place
## becomes home. Position and size tween together.
func relocate(at: Vector3, factor: float, duration: float) -> Tween:
	home_position = at
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", at, duration)
	tween.tween_property(self, "scale", Vector3.ONE * factor, duration)
	return tween


## Colors the ring under the unit. Color.TRANSPARENT hides it.
func set_ring(color: Color) -> void:
	_ring.visible = color.a > 0
	_ring_material.albedo_color = color


## World position where the name and HP bar are drawn.
func status_anchor() -> Vector3:
	return global_position + Vector3.UP * _config.status_height * scale.y * _anchor_mult


## World position where damage numbers appear.
func number_anchor() -> Vector3:
	return global_position + Vector3.UP * _config.number_height * scale.y * _anchor_mult


func move_to(target: Vector3, duration: float) -> Tween:
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target, duration)
	return tween


func flash() -> Tween:
	var tween := create_tween()
	if _material == null:
		play_hit()
		if _overlay != null:
			_overlay.albedo_color = Color(_config.hit_flash_color, 0.6)  # tune-ok
			tween.tween_property(_overlay, "albedo_color", _overlay_base, _config.hit_flash_duration)
		else:
			tween.tween_interval(_config.hit_flash_duration)
		return tween
	_material.albedo_color = _config.hit_flash_color
	tween.tween_property(_material, "albedo_color", _base_color, _config.hit_flash_duration)
	return tween


## The boss look for phase `index` (0 = opening): a tint over the model and a colored light, from the skin's data.
func set_phase_look(index: int) -> void:
	if _skin == null:
		return
	var tint := Color(1, 1, 1, 0)
	if not _skin.phase_tints.is_empty():
		tint = _skin.phase_tints[mini(index, _skin.phase_tints.size() - 1)]
	_overlay_base = tint
	if _overlay != null:
		_overlay.albedo_color = tint
	elif _material != null:
		_material.albedo_color = _base_color.lerp(Color(tint, 1.0), tint.a)
	var glow := 0.0
	if not _skin.phase_glow.is_empty():
		glow = _skin.phase_glow[mini(index, _skin.phase_glow.size() - 1)]
	if _glow_light == null and glow > 0.0:
		_glow_light = OmniLight3D.new()
		_glow_light.omni_range = _config.chest_height * 3.0 * _anchor_mult  # tune-ok
		_glow_light.position = Vector3.UP * _config.chest_height * _anchor_mult
		add_child(_glow_light)
	if _glow_light != null:
		_glow_light.light_color = Color(tint, 1.0) if tint.a > 0.0 else Color.WHITE  # tune-ok
		_glow_light.light_energy = glow


## A stagger: the body rocks side to side and settles (a broken boss charge).
func wobble(degrees: float, swing_time: float, swings: int) -> void:
	if _wobble != null:
		_wobble.kill()
	var node: Node3D = _model if _model != null else _body
	_wobble = create_tween()
	for i in swings:
		var k := 1.0 - float(i) / float(swings)
		_wobble.tween_property(node, "rotation_degrees:x", degrees * k * (1.0 if i % 2 == 0 else -1.0), swing_time)  # tune-ok
	_wobble.tween_property(node, "rotation_degrees:x", 0.0, swing_time)


func play_defeat() -> Tween:
	set_ring(Color.TRANSPARENT)
	_pick_area.input_ray_pickable = false
	var tween := create_tween().set_parallel()
	if _motion != null:
		_motion.defeat()
		var style := _skin.motion_style
		if fx != null:
			fx.dust(global_position, style.dust_color, 14)  # tune-ok
		tween.tween_interval(maxf(_config.defeat_duration, style.defeat_time))
		tween.chain().tween_callback(_body.hide)
		return tween
	if _has_clip(&"defeat"):
		var clip: StringName = _clips[&"defeat"]
		_anim.play(clip)
		_anim.get_animation(clip).loop_mode = Animation.LOOP_NONE
		# Models play the clip instead of sinking; wait for it, then hide.
		tween.tween_interval(maxf(_config.defeat_duration, _anim.get_animation(clip).length))
		tween.chain().tween_callback(_body.hide)
		return tween
	tween.tween_property(self, "position:y", home_position.y - _config.defeat_sink_depth, _config.defeat_duration)
	for mat in [_material, _visor_material]:
		if mat != null:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tween.tween_property(mat, "albedo_color:a", 0.0, _config.defeat_duration)
	# Hide it fully at the end (also covers models, which don't fade yet).
	tween.chain().tween_callback(_body.hide)
	return tween


func _on_pick_input(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape: int) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
