class_name BladeWorks
extends StageSet
## The sword wasteland Unlimited Blade Works, one set for the two heroes who share it: cracked ground, swords like grave
## markers, huge gears far off. A ring of fire runs outward and opens it. The hero's own scene (<hero>_unlimited_blade_works.tscn)
## only changes the colours and the air below; every part reads them (blade_works_common.gdshaderinc).
## States: `open` (0 to 1: the ring runs, the light fills the picture, the world stands), `idle` (loops), `close` (backwards).

## 0 = nothing there yet, 1 = it all stands. The clips move it.
@export_range(0.0, 1.0) var opened := 1.0:
	set(value):
		opened = value
		_hand(&"opened", value)
@export_group("Sky")
## The sky at the horizon; far things fade into it.
@export var horizon: Color
@export var middle: Color
@export var top: Color
@export_group("Light")
@export var sunlight: Color
@export var sunlight_strength := 1.0
@export var shade: Color
@export var fire: Color
@export var fire_strength := 1.0
@export_group("Air")
## The haze begins this many metres from the camera, is thickest at `haze_to`, and covers this share there.
@export var haze_from := 0.0
@export var haze_to := 1.0
@export_range(0.0, 1.0) var haze_most := 0.0
## Smoke, embers and the line of fire at the edge: 0 = clear air.
@export_range(0.0, 1.0) var smoke := 0.0


func _ready() -> void:
	_hand(&"opened", opened)
	_hand(&"haze_color", _linear(horizon))
	_hand(&"middle_color", _linear(middle))
	_hand(&"top_color", _linear(top))
	_hand(&"sun_color", _linear(sunlight) * sunlight_strength)
	_hand(&"shade_color", _linear(shade))
	_hand(&"fire_color", _linear(fire) * fire_strength)
	_hand(&"air", Vector4(haze_from, haze_to, haze_most, smoke))
	for part in get_children():
		if part is GeometryInstance3D:  # the stage's rim light would wash out the shadows on the ground
			(part as GeometryInstance3D).layers = ToonLook.layer_mask()
	for part: GeometryInstance3D in [$Embers, $Smoke]:
		part.visible = smoke > 0.0


func _hand(parameter: StringName, value: Variant) -> void:
	for part in get_children():
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).set_instance_shader_parameter(parameter, value)


static func _linear(color: Color) -> Vector3:
	var c := color.srgb_to_linear()
	return Vector3(c.r, c.g, c.b)
