class_name CombatantView
extends Node3D
## One unit on the battlefield, keyed by its Combatant.key. Shows the skin's
## model_scene when it has one, otherwise a capsule in the skin's
## placeholder_color with a small visor on the front so you can see which way
## it faces. Only visuals: it never reads or changes the battle rules.

signal clicked(view: CombatantView)

## Placeholder details (not tuning): where the visor sits on the capsule, as a
## share of the capsule's height, and its size as a share of the radius.
const VISOR_HEIGHT_SHARE := 0.78  # tune-ok
const VISOR_SIZE_SHARE := 0.6  # tune-ok

var key: String
var home_position: Vector3

var _config: BattlePresentationConfig
var _material: StandardMaterial3D
var _visor_material: StandardMaterial3D
var _ring_material: StandardMaterial3D
var _base_color: Color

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
	_base_color = skin.placeholder_color if skin != null else Color.WHITE
	if skin != null and skin.model_scene != null:
		_body.add_child(skin.model_scene.instantiate())
	else:
		_build_capsule()
	var shape := CapsuleShape3D.new()
	shape.height = config.capsule_height
	shape.radius = config.capsule_radius
	_pick_shape.shape = shape
	_pick_shape.position.y = config.capsule_height / 2.0  # tune-ok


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
	var size := _config.capsule_radius * VISOR_SIZE_SHARE
	box.size = Vector3(size * 2.0, size, size)  # tune-ok
	visor.mesh = box
	_visor_material = StandardMaterial3D.new()
	_visor_material.albedo_color = Color.BLACK
	visor.material_override = _visor_material
	# Godot's "forward" is -Z, the side look_at() turns toward the target.
	visor.position = Vector3(0, _config.capsule_height * VISOR_HEIGHT_SHARE, -_config.capsule_radius)
	_body.add_child(visor)


## Puts the view at its battle position, facing `look_target` (height ignored).
func place(at: Vector3, look_target: Vector3) -> void:
	home_position = at
	position = at
	look_at(Vector3(look_target.x, at.y, look_target.z), Vector3.UP)


## Colors the ring under the unit. Color.TRANSPARENT hides it.
func set_ring(color: Color) -> void:
	_ring.visible = color.a > 0
	_ring_material.albedo_color = color


## World position where the name and HP bar are drawn.
func status_anchor() -> Vector3:
	return global_position + Vector3.UP * _config.status_height


## World position where damage numbers appear.
func number_anchor() -> Vector3:
	return global_position + Vector3.UP * _config.number_height


func move_to(target: Vector3, duration: float) -> Tween:
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target, duration)
	return tween


func flash() -> Tween:
	var tween := create_tween()
	if _material == null:
		tween.tween_interval(_config.hit_flash_duration)
		return tween
	_material.albedo_color = _config.hit_flash_color
	tween.tween_property(_material, "albedo_color", _base_color, _config.hit_flash_duration)
	return tween


func play_defeat() -> Tween:
	set_ring(Color.TRANSPARENT)
	_pick_area.input_ray_pickable = false
	var tween := create_tween().set_parallel()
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
