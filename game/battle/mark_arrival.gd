class_name MarkArrival
extends MeshInstance3D
## How a shield's thin mark (ShieldMarkLook) comes to a hero in a move: when the wave over the floor reaches him, the same
## six-sided line is drawn large round his upper body, stands a moment and settles into the mark. There is only ever ONE
## shape: the lasting mark, which the status puts on the hero, stays hidden until this one lies exactly on it. A hero who
## already wears the mark sees his own mark open up and settle again.
## Use it as the scene of an fx_schedule entry with attach EACH_ALLY, without `delay_per_metre`: it starts for everybody
## when the wave starts, so that a mark that comes before the wave stays hidden too. A child AudioStreamPlayer named
## Tone sounds when the shape starts. The numbers are in the scene. Look only.

@export var look: ShieldMarkLook
## How fast the wave runs, metres a second.
@export var wave_speed: float
## The height of its middle over the floor, large, and as the mark.
@export var middle: float
@export var rest: float
## Seconds: drawn from below (or opened up from a worn mark), standing, closing into the mark.
@export var draws: float
@export var stands: float
@export var settles: float
## How strong the lines are while it is large.
@export_range(0.0, 1.0) var strength: float  # tune-ok

var _actor: Node3D
var _ally: Node3D
var _mat: ShaderMaterial
var _t := 0.0  # seconds since the wave reached him, below 0 before
var _worn := false  # he had the mark before the wave
var _started := false


func set_fighter(actor: Node3D) -> void:
	_actor = actor


func set_ally(ally: Node3D) -> void:
	_ally = ally


func _ready() -> void:
	visible = false
	if _ally == null or look == null:
		set_process(false)
		return
	_mat = material_override as ShaderMaterial
	for field in ["color", "crest_share", "shine", "toward_camera", "line", "width"]:
		_mat.set_shader_parameter(field, look.get(field))
	if is_instance_valid(_actor):
		_t = -_actor.global_position.distance_to(_ally.global_position) / wave_speed
	_worn = worn_mark() != null
	_ally.child_entered_tree.connect(_hide_new)


func _exit_tree() -> void:
	if is_instance_valid(_ally):
		if _ally.child_entered_tree.is_connected(_hide_new):
			_ally.child_entered_tree.disconnect(_hide_new)
		_show_mark(true)


## The lasting mark with this look on the hero, null before the status has put it there.
func worn_mark() -> MeshInstance3D:
	if not is_instance_valid(_ally):
		return null
	for child in _ally.get_children():
		if child.has_meta(&"mark") and child.get_meta(&"mark") == look and not child.is_queued_for_deletion():
			return child as MeshInstance3D
	return null


func _hide_new(child: Node) -> void:
	if child.has_meta(&"mark") and child.get_meta(&"mark") == look:
		(child as MeshInstance3D).visible = false


func _show_mark(on: bool) -> void:
	var mark := worn_mark()
	if mark != null:
		mark.visible = on


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(_ally):
		visible = false
		set_process(false)
		return
	if _t < 0.0:
		return
	if not _started:
		_started = true
		visible = true
		var tone := get_node_or_null(^"Tone") as AudioStreamPlayer
		if tone != null:
			tone.play()
	var mark := worn_mark()
	var settled := smoothstep(0.0, settles, _t - draws - stands)
	if _worn:
		settled = maxf(settled, 1.0 - smoothstep(0.0, draws, _t))
	if mark != null and _t >= draws + stands + settles and is_equal_approx(mark.scale.x, 1.0):
		_ally.child_entered_tree.disconnect(_hide_new)
		mark.visible = true
		visible = false
		set_process(false)
		return
	_show_mark(false)
	var faint: float = (mark.material_override as ShaderMaterial).get_shader_parameter("strength") if mark != null else look.strength
	_mat.set_shader_parameter("settled", settled)
	_mat.set_shader_parameter("drawn", 1.0 if _worn else minf(_t / draws, 1.0))
	_mat.set_shader_parameter("strength", lerpf(strength, faint, settled))
	var at_rest := mark.position.y if mark != null else rest
	var moved: Vector3 = _ally.path_offset() if _ally.has_method(&"path_offset") else Vector3.ZERO  # she took a step
	global_position = _ally.to_global(Vector3.UP * lerpf(middle, at_rest, settled)) + moved
