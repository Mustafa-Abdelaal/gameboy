class_name SplashCardLook
extends Resource
## The look of a full-screen 2D splash card (SplashCard): the live battle picture dimmed and blurred, a swirl
## of blue / white / violet ribbons, jagged black-and-red streaks from one point, and a splash image on top
## (it starts as a black silhouette and is revealed). Presentation only. Times are game seconds from the
## moment the card appears; 0..1 positions are shares of the screen.

@export var id: StringName
@export_group("Splash image")
@export var splash: Texture2D
## The picture carries the move's title itself: the hero's name bar stays away while it shows.
@export var has_title: bool = false
## Seconds into the card when the splash, the ribbons and the streaks appear (before it only the backdrop shows).
@export var splash_start: float = 1.0
## Height of the (square) image as a share of the screen height.
@export var splash_height: float = 1.1  # tune-ok
## Where the middle of the image sits.
@export var splash_centre: Vector2 = Vector2(0.5, 0.5)  # tune-ok
## The image is this much bigger when it appears and settles to 1 over `settle_seconds`, then keeps creeping
## to `drift_scale` until the card ends.
@export var scale_from: float = 1.1  # tune-ok
@export var settle_seconds: float = 0.3  # tune-ok
@export var drift_scale: float = 0.97  # tune-ok
## First `silhouette_seconds` the image is `silhouette_color` (a flat shape), then it is revealed over `reveal_seconds`.
@export var silhouette_seconds: float = 0.1  # tune-ok
@export var reveal_seconds: float = 0.12  # tune-ok
@export var silhouette_color: Color = Color(0, 0, 0, 1)  # tune-ok
@export_group("Backdrop")
## Seconds the dim and blur take to come in, from 0.
@export var backdrop_in: float = 0.3  # tune-ok
## 0 = the picture as it is, 1 = black.
@export_range(0.0, 1.0) var backdrop_dim: float = 0.8  # tune-ok
## How strong the blur is (mip level of the picture) and a tint multiplied over it.
@export var backdrop_blur: float = 3.0  # tune-ok
@export var backdrop_tint: Color = Color(0.7, 0.8, 1, 1)  # tune-ok
## 0..1: how much darker the corners are.
@export_range(0.0, 1.0) var backdrop_vignette: float = 0.5  # tune-ok
@export_group("Ribbons")
@export var ribbon_in: float = 0.15  # tune-ok
@export var ribbon_centre: Vector2 = Vector2(0.5, 0.5)  # tune-ok
@export var ribbon_colors: Array[Color] = [Color(0.15, 0.35, 1, 1), Color(0.85, 0.93, 1, 1), Color(0.35, 0.12, 0.7, 1)]  # tune-ok
@export var ribbon_arms: Array[float] = [3.0, 5.0, 4.0]  # tune-ok
## Twist per ribbon set (turns per unit of log-radius) and how fast each set turns (radians per second).
@export var ribbon_swirl: Array[float] = [1.4, -1.0, 1.9]  # tune-ok
@export var ribbon_speed: Array[float] = [0.9, -0.6, 0.4]  # tune-ok
@export var ribbon_sharpness: float = 5.0  # tune-ok
@export var ribbon_strength: float = 1.3  # tune-ok
## Radius (screen heights) where the ribbons start and where they have faded out.
@export var ribbon_inner: float = 0.1  # tune-ok
@export var ribbon_outer: float = 1.0  # tune-ok
## Brightness of the glow in the middle.
@export var core_strength: float = 0.6  # tune-ok
@export_group("Streaks")
@export var streak_in: float = 0.12  # tune-ok
## The point they shoot out of (the cane head, as a share of the screen).
@export var streak_origin: Vector2 = Vector2(0.4, 0.62)  # tune-ok
@export var streak_count: float = 14.0  # tune-ok
## Longest streak and half its width at the root, both in screen heights.
@export var streak_length: float = 0.9  # tune-ok
@export var streak_width: float = 0.04  # tune-ok
@export var streak_jag: float = 0.02  # tune-ok
@export var streak_black: Color = Color(0.02, 0, 0.04, 1)  # tune-ok
@export var streak_red: Color = Color(0.95, 0.08, 0.2, 1)  # tune-ok
@export_range(0.0, 1.0) var streak_alpha: float = 0.9  # tune-ok


func validate() -> Array[String]:
	var out: Array[String] = []
	if splash == null:
		out.append("splash card %s: no splash image" % id)
	if splash_height <= 0.0 or scale_from <= 0.0 or drift_scale <= 0.0:
		out.append("splash card %s: splash_height, scale_from and drift_scale must be above 0" % id)
	if settle_seconds <= 0.0 or backdrop_in <= 0.0 or ribbon_in <= 0.0 or streak_in <= 0.0 or reveal_seconds <= 0.0:
		out.append("splash card %s: the fade times must be above 0" % id)
	if splash_start < 0.0 or silhouette_seconds < 0.0:
		out.append("splash card %s: a start time is negative" % id)
	var n := ribbon_colors.size()
	if n == 0 or n > 3 or ribbon_arms.size() != n or ribbon_swirl.size() != n or ribbon_speed.size() != n:  # tune-ok
		out.append("splash card %s: ribbons need 1 to 3 sets, with a colour, arms, swirl and speed for each" % id)
	if ribbon_outer <= ribbon_inner or streak_count < 1.0:
		out.append("splash card %s: ribbon_outer must be above ribbon_inner and streak_count at least 1" % id)
	return out
