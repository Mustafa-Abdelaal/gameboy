class_name WeaponTrailLook
extends Resource
## The look of a weapon trail (B23): a ribbon between a base point and a tip point on the held
## weapon, left behind while the move's trail cue is on. A skin points at one (`weapon_trail`);
## no reference means no trail. Presentation only: every number here is meant to be tuned.

@export var id: StringName
## Seconds a ribbon slice lives. It is this fighter's clock seconds, so a hit-stop holds the ribbon.
@export var lifetime: float = 0.25  # tune-ok
## Hard cap on slices (one per frame of the fighter's clock), so a long swing cannot grow without end.
@export var max_samples: int = 24  # tune-ok
## The two edges of the ribbon, in the weapon scene's own space (metres): where the blade meets
## the hilt, and the point of the blade.
@export var base_point: Vector3 = Vector3.ZERO
@export var tip_point: Vector3 = Vector3(0, 0, -1)
## Colour at the base edge and at the tip edge (alpha = how see-through at full strength).
@export var base_color: Color = Color(1, 0.6, 0.2, 0.2)  # tune-ok
@export var tip_color: Color = Color(1, 0.9, 0.6, 0.9)  # tune-ok
## Multiplies the colour's red, green and blue. Above 1 it is brighter than white and blooms.
@export var brightness: float = 1.5  # tune-ok
## How fast the ribbon fades with age: 1 = straight line, 2 = fast at first then a soft tail.
@export var fade_power: float = 1.5  # tune-ok
## In-between slices drawn on a spline between two real slices, so a fast dash bends smoothly.
@export var subdivisions: int = 4  # tune-ok
## How fast the ribbon's width narrows with age: 1 = straight line to nothing, 2 = stays wide, then closes.
@export var taper_power: float = 1.0  # tune-ok
## Share of the width (0 to 0.5) at each edge that fades to see-through, so the edges are soft.
@export var edge_softness: float = 0.5  # tune-ok
## When the base point jumps farther than this in one slice (a teleport; a fast dash is about 2 m a frame), the old
## ribbon is dropped so no long strip is drawn across the screen (metres).
@export var break_distance: float = 4.0  # tune-ok

## The shared material, built once and used by every ribbon of this look.
var runtime_material: ShaderMaterial


## Forgets the shared material, so the next ribbon builds it again from the current numbers (the F10
## panel calls this after an edit; a trail switching on picks the new material up).
func drop_runtime() -> void:
	runtime_material = null


func validate() -> Array[String]:
	var out: Array[String] = []
	var label := "weapon trail %s" % id
	if id == &"":
		out.append("weapon trail: id is empty")
	if lifetime <= 0.0:
		out.append("%s: lifetime must be above 0" % label)
	if max_samples < 2:  # tune-ok
		out.append("%s: max_samples must be at least 2" % label)
	if base_point.is_equal_approx(tip_point):
		out.append("%s: base_point and tip_point are the same spot" % label)
	if brightness < 0.0:
		out.append("%s: brightness is below 0" % label)
	if fade_power <= 0.0:
		out.append("%s: fade_power must be above 0" % label)
	if subdivisions < 0 or subdivisions > 16:  # tune-ok
		out.append("%s: subdivisions must be 0 to 16" % label)
	if taper_power <= 0.0:
		out.append("%s: taper_power must be above 0" % label)
	if edge_softness < 0.0 or edge_softness > 0.5:  # tune-ok
		out.append("%s: edge_softness must be 0 to 0.5" % label)
	if break_distance <= 0.0:
		out.append("%s: break_distance must be above 0" % label)
	if base_color.a <= 0.0 and tip_color.a <= 0.0:
		out.append("%s: both colours are fully see-through, the ribbon would be invisible" % label)
	return out
