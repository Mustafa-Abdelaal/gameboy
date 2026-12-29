@tool
class_name MeteorRock
extends Node3D
## One of the two meteors of Madara's ultimate (assets/effects/madara/meteor/meteor_first.tscn and meteor_second.tscn).
## Its middle is this node; move, turn and hide it like any node. Every value below can be a track of an AnimationPlayer.
## Under Body: Whole (the rock in one piece), Blocks (the same rock as 13 loose pieces: Block0 to Block11 and Core), and Trail (dust, crumbs).

const DAY := &"day"
const HAZE := &"haze"
const CRACK := &"crack"
const STREAM := &"stream"
const AMOUNT := &"amount"
const DUST_GONE := 0.12      # broken: from here on no pale lines are left on the edges

## How large it is: metres from its middle to its surface.
@export var radius := 1.0:
	set(value):
		radius = value
		_show()
## 0 = whole. Up to 1 pale dust runs along the lines where it will break, starting at the top (`crack_from` in its material).
## It is gone by itself as soon as the blocks come apart.
@export_range(0.0, 1.0) var crack := 0.0:
	set(value):
		crack = value
		_show()
## 0 = in one piece, 1 = the blocks are as far apart as `spread` says. It may go on above 1.
@export_range(0.0, 1.0, 0.01, "or_greater") var broken := 0.0:
	set(value):
		broken = value
		_show()
## How far a block of middling size is thrown outward, how far all of them sink, both in radii, and how far they turn, in radians.
@export var spread := 1.0
@export var sink := 0.0
@export var turning := 1.0
## 1 = in daylight, 0 = in the full shade of the other rock.
@export_range(0.0, 1.0) var day := 1.0:
	set(value):
		day = value
		_show()
## 1 = lost in the air between it and the camera. A little of it makes the rock look far away and huge.
@export_range(0.0, 1.0) var haze := 0.0:
	set(value):
		haze = value
		_show()
## Where the dust and crumbs go, in radii per second: up while the rock falls, down while it hangs still.
@export var stream := Vector3.ZERO:
	set(value):
		stream = value
		_show()
## How much of the dust and crumbs is there.
@export_range(0.0, 1.0) var trail := 1.0:
	set(value):
		trail = value
		_show()
@export var material: Material

var _rests: Dictionary[MeshInstance3D, Vector3] = {}
var _middling := 1.0


func _ready() -> void:
	var sizes := 0.0
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if $Body/Trail.is_ancestor_of(part):
			continue
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if $Body/Blocks.is_ancestor_of(part):
			_rests[part] = part.position
			sizes += part.get_aabb().size.length()
	_middling = sizes / maxi(_rests.size(), 1)
	_show()


func _show() -> void:
	if not is_node_ready():
		return
	$Body.scale = Vector3.ONE * radius
	var loose := broken > 0.0 or crack > 0.0
	$Body/Whole.visible = not loose
	$Body/Blocks.visible = loose
	$Body/Trail.visible = trail > 0.0
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if $Body/Trail.is_ancestor_of(part):
			part.set_instance_shader_parameter(STREAM, stream)
			part.set_instance_shader_parameter(AMOUNT, trail)
		else:
			part.set_instance_shader_parameter(DAY, day)
			part.set_instance_shader_parameter(HAZE, haze)
			part.set_instance_shader_parameter(CRACK, crack if broken <= 0.0 else 0.0 if broken >= DUST_GONE else crack * (1.0 - broken / DUST_GONE))
	for block in _rests:
		var out := _rests[block].normalized()
		# a small block flies farther and turns faster than a large one
		var light := _middling / block.get_aabb().size.length()
		block.position = _rests[block] + (out * spread * light + Vector3.DOWN * sink * broken) * broken
		var axis := out.cross(Vector3.UP + Vector3.RIGHT)
		block.basis = Basis(axis.normalized(), turning * light * broken) if not axis.is_zero_approx() else Basis.IDENTITY
