class_name ImpactFrame
extends MeshInstance3D
## The impact frame (B25): for a couple of frames the fighters are flat ink on white paper with radial
## lines. Every number is in the "Impact frame" group of content/presentation/feedback.tres.
##
## While it shows, every fighter mesh wears `impact_ink.gdshader` as its material overlay, which paints it
## and marks its pixels in the stencil buffer; this node is the paper quad that fills all other pixels.
## The camera wears a copy of the stage's environment without glow and tone mapping, so white is pure white
## and nothing glows into the black. Only those two slots change (overlay and camera environment), never a
## shared material or environment, so putting the old values back restores everything.
##
## Safety rule (photosensitivity): FlashLimiter decides whether one may show.

const INK_SHADER := preload("res://game/battle/impact_ink.gdshader")
const PAPER_SHADER := preload("res://game/battle/impact_paper.gdshader")
## Draw order: after every effect (they all use 0), the ink first and then the paper.
const INK_PRIORITY := 10  # tune-ok
const PAPER_PRIORITY := 11  # tune-ok
const NEVER := -1

var _ink := ShaderMaterial.new()
var _paper := ShaderMaterial.new()
var _worn: Array[Dictionary] = []  # {mesh, was}: the meshes wearing the ink and the overlay each had before
var _showing := false
var _left := 0.0  # game seconds still to show
var _whole := 0.0  # game seconds it shows in all
var _run := 0.0  # how far out the lines begin; they run in to their places while it shows (0 = they stand still)
var _shown_on := NEVER  # the process frame it started in, which doesn't count down
var _warm_left := 0  # frames of the invisible warm-up draw still to go
var _fx: EffectsPlayer
var _camera: Camera3D
var _environment_was: Environment


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # opening the pause menu must not leave the paper up
	_ink.shader = INK_SHADER
	_ink.render_priority = INK_PRIORITY
	_paper.shader = PAPER_SHADER
	_paper.render_priority = PAPER_PRIORITY
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0  # the whole screen in clip space  # tune-ok
	mesh = quad
	material_override = _paper
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0  # the shader places it on screen, so never cull it  # tune-ok
	visible = false


## `fx` owns the other full-screen layers, which step aside while the paper shows.
func setup(fx: EffectsPlayer, camera: Camera3D) -> void:
	_fx = fx
	_camera = camera


func is_showing() -> bool:
	return _showing


## Shows one impact frame over `views` (CombatantView), the lines running toward `center` (0..1 on screen).
## False when the player switched flashes off or FlashLimiter refuses it. `finisher` = the last hit of an ultimate.
## `seconds` above 0 (an `impact` cue) = this long instead of `impact_frames`, with the lines running inward.
func play(lib: FeedbackLibrary, views: Array, center: Vector2, finisher := false, seconds := 0.0) -> bool:
	if _showing or not SaveStore.flashes_on() or not FlashLimiter.begin(self, lib.flash_min_gap, finisher):
		return false
	_take_off()  # a warm-up may still be drawing
	_showing = true
	_whole = seconds if seconds > 0.0 else lib.impact_seconds()
	_left = _whole
	_run = lib.impact_line_travel if seconds > 0.0 else 0.0
	_shown_on = Engine.get_process_frames()
	_ink.set_shader_parameter("ink", lib.impact_ink)
	_paper.set_shader_parameter("ink", lib.impact_ink)
	_paper.set_shader_parameter("paper", lib.impact_paper)
	_paper.set_shader_parameter("center", center)
	_paper.set_shader_parameter("line_run", _run)
	_paper.set_shader_parameter("line_count", float(lib.impact_line_count))
	_paper.set_shader_parameter("line_inner", lib.impact_line_inner)
	_paper.set_shader_parameter("line_start_spread", lib.impact_line_start_spread)
	_paper.set_shader_parameter("line_width", lib.impact_line_width)
	_paper.set_shader_parameter("line_width_spread", lib.impact_line_width_spread)
	_paper.set_shader_parameter("line_fade", lib.impact_line_fade)
	_put_on(views)
	_fx.set_screen_layers_off(true)
	_environment_was = _camera.environment
	_camera.environment = _plain_environment()
	return true


## Ends the frame (or the warm-up) now and puts everything back. Safe to call at any time.
func stop() -> void:
	if _showing:
		_showing = false
		FlashLimiter.end(self)
		if is_instance_valid(_fx):
			_fx.set_screen_layers_off(false)
		if is_instance_valid(_camera):
			_camera.environment = _environment_was
		_environment_was = null
	_take_off()


## Draws both materials fully transparent on `views` for a few frames, so the first real one does not
## wait for its shaders to compile.
func warm_up(views: Array) -> void:
	if _showing:
		return
	_take_off()
	_ink.set_shader_parameter("ink", Color.TRANSPARENT)
	_paper.set_shader_parameter("paper", Color.TRANSPARENT)
	_warm_left = EffectsPlayer.WARM_FRAMES
	_put_on(views)


func _process(delta: float) -> void:
	if _showing:
		if Engine.get_process_frames() == _shown_on:
			return
		_left -= delta  # game time: slow motion stretches it, like the hit-stop
		if _left <= 0.0001:  # float rounding  # tune-ok
			stop()
		elif _run > 0.0:
			_paper.set_shader_parameter("line_run", _run * _left / _whole)
	elif _warm_left > 0:
		_warm_left -= 1
		if _warm_left == 0:
			_take_off()


func _exit_tree() -> void:
	stop()


## A copy of the environment in use that shows colours exactly as they are.
func _plain_environment() -> Environment:
	var current := _environment_was if _environment_was != null else get_world_3d().environment
	var env: Environment = current.duplicate() if current != null else Environment.new()
	env.glow_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.adjustment_enabled = false
	return env


func _put_on(views: Array) -> void:
	for view: CombatantView in views:
		for body in view.body_meshes():
			_worn.append({"mesh": body, "was": body.material_overlay})
			body.material_overlay = _ink
	visible = true


func _take_off() -> void:
	for item in _worn:
		if is_instance_valid(item["mesh"]):  # a fighter may have been freed while it showed
			item["mesh"].material_overlay = item["was"]
	_worn.clear()
	_warm_left = 0
	visible = false
