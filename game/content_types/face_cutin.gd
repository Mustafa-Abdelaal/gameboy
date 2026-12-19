class_name FaceCutin
extends Resource
## The slanted panel with a live close-up of the hero's face at the start of her ultimate (FaceCutinPanel).
## Screen numbers are in pixels of the 1920x1080 design screen, times in seconds. Presentation only.

@export var id: StringName

@export_group("Panel")
## Size of the panel and where its centre rests on the screen.
@export var size: Vector2
@export var center: Vector2
## How far the side edges lean: the sideways offset from bottom to top (below the panel's width).
@export var slant: float
@export var edge_color: Color
@export var edge_width: float

@export_group("Timing")
## Wait after the takeover starts, slide in, stay, slide out. The slide starts this far to the left.
@export var delay: float
@export var in_seconds: float
@export var hold_seconds: float
@export var out_seconds: float
@export var slide_distance: float

@export_group("Camera")
## Metres in front of the face, and its vertical view angle.
@export var distance: float
@export var fov: float
## Degrees the camera stands to the side of straight in front.
@export var yaw_degrees: float
## Metres from the head bone up to the middle of the face.
@export var aim_height: float
## Metres the camera closes in while the panel is up.
@export var push_in: float


func validate() -> Array[String]:
	var errors: Array[String] = []
	if size.x <= 0.0 or size.y <= 0.0:
		errors.append("face cut-in: size must be above 0")
	if absf(slant) >= size.x:
		errors.append("face cut-in: slant must be below the width")
	if delay < 0.0 or in_seconds <= 0.0 or hold_seconds < 0.0 or out_seconds <= 0.0:
		errors.append("face cut-in: bad timing")
	if fov <= 0.0 or fov >= 180.0 or push_in < 0.0 or distance <= push_in:  # tune-ok
		errors.append("face cut-in: bad camera (fov 0-180, distance above push_in)")
	return errors
