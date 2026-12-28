class_name WindowFit
extends RefCounted
## Fits the game window to an exact 16:9 size that sits on the current screen.
## window_set_size only sets the inner area, so the title bar and borders are
## added on top; this keeps the whole window (with borders) inside the usable
## screen area and centres it.

const MIN_WIDTH := 960  # UI limit, not gameplay: the smallest window every menu fits in (16:9, so 960x540)
const FILL_REQUEST := 1920  # UI limit: ask for this wide, fit_size shrinks it to the biggest 16:9 that fits the screen
const PICKED_KEY := "window_picked"


## True only when the owner picked a window size in Options (saved as window_picked in save.cfg).
## The older name, window_custom, is not read any more: it could hold 1280 x 720 without a real choice,
## and that small window was the main reason the game looked coarse (docs/research/sharpness.md).
static func is_custom() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SaveStore._path()) != OK:
		return false
	return bool(cfg.get_value("settings", PICKED_KEY, false))


static func set_custom(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SaveStore._path())  # a missing file just gives an empty config
	cfg.set_value("settings", PICKED_KEY, on)
	cfg.save(SaveStore._path())


## Pure math. Returns the largest 16:9 inner size not wider than requested_width
## that fits in usable_size once border_size (decorations) is added.
static func fit_size(requested_width: int, usable_size: Vector2i, border_size: Vector2i) -> Vector2i:
	var max_w_by_width := usable_size.x - border_size.x
	var max_w_by_height := int(floor(float(usable_size.y - border_size.y) * 16.0 / 9.0))
	var w := mini(requested_width, mini(max_w_by_width, max_w_by_height))
	w = maxi(w, MIN_WIDTH)
	return Vector2i(w, int(round(float(w) * 9.0 / 16.0)))


## Sizes and centres the window. Returns the inner size used (the 16:9 one).
## Does nothing in headless runs or when not windowed; returns Vector2i.ZERO then.
static func apply(requested_width: int) -> Vector2i:
	if DisplayServer.get_name() == "headless":
		return Vector2i.ZERO
	DisplayServer.window_set_min_size(Vector2i(MIN_WIDTH, roundi(MIN_WIDTH * 9.0 / 16.0)))
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return Vector2i.ZERO
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var border := DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	var size := fit_size(requested_width, usable.size, border)
	DisplayServer.window_set_size(size)
	var outer := DisplayServer.window_get_size_with_decorations()
	DisplayServer.window_set_position(usable.position + (usable.size - outer) / 2)
	return size


## Draws this viewport's 3D picture bigger (content/options) when the player's "Sharper picture" switch is on,
## and at its real size when it is off. The 2D interface keeps its size either way.
static func apply_sharp(viewport: Viewport) -> void:
	var options := Content.registry.options()
	var sharp := options != null and SaveStore.sharp_picture_on()
	viewport.scaling_3d_scale = options.sharp_picture_scale if sharp else 1.0  # tune-ok


## The same at game start. Films and stills (tools/lib_capture.sh adds --capture) keep the real size:
## they run with an empty save, so they would otherwise all get slower.
static func apply_sharp_at_start(viewport: Viewport, user_args: PackedStringArray) -> void:
	if not "--capture" in user_args:
		apply_sharp(viewport)


## Width to save: the fitted 16:9 width of the current window (or the raw width if it cannot be fitted).
static func current_fitted_width() -> int:
	var size := DisplayServer.window_get_size()
	if DisplayServer.get_name() == "headless":
		return size.x
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var border := DisplayServer.window_get_size_with_decorations() - size
	return fit_size(size.x, usable.size, border).x
