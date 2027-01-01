class_name CombatantView
extends Node3D
## One unit on the battlefield, keyed by its Combatant.key. Shows the skin's
## model_scene when it has one, otherwise a capsule in the skin's
## placeholder_color with a small visor on the front so you can see which way
## it faces. Only visuals: it never reads or changes the battle rules.

signal clicked(view: CombatantView)

const BACK_GLOW := preload("res://game/battle/back_glow.gd")

var key: String
var home_position: Vector3

var _config: BattlePresentationConfig
var _frozen := false  # a hit-stop is holding the body
var _freeze_left := 0.0  # game seconds of hit-stop still to hold
var _freeze_pace := 0.0  # the share of its own pace the body keeps meanwhile: 0 = it stands still
var _time_factor := 1.0  # this fighter's own clock: 1 normal, below 1 slowed, 0 stopped
var _stopped := false  # the whole world stands still for this fighter (WorldStop), whatever its factor is
var _cloth_sim: SpringBoneSimulator3D  # the coat/skirt springs, or null
var _cloth_pace: ClothPace  # keeps the springs the same at any picture rate, or null (SkirtPhysicsData.reference_rate)
var _cloth_limit: LimitAngularVelocityModifier3D  # how fast a cloth bone may turn, or null (max_turn_speed)
var _cloth_time := 0.0  # this fighter's own clock for the wind sway, advanced by tick()
var _skeleton: Skeleton3D  # the model's skeleton (first one), driven by hand with the clip
var _companion: CompanionView  # the skin's second model, or null
var _aura: AuraFx  # the fire the skin carries, null = none
var _move_tweens: Array[Tween] = []
const HELD_TWEEN := &"clock_held"  # meta on a movement tween the clock has paused
var _material: StandardMaterial3D
var _visor_material: StandardMaterial3D
var _ring_material: StandardMaterial3D
var _base_color: Color
var _tint_model := true
var _anim: AnimationPlayer
var _model: Node3D
var _skin: SkinData
var _map: AnimationMap  # the character's animation map (spec 06), or null
var _holder_id: StringName
var _weapon_class: StringName  # class of the held run weapon, empty = none
var _weapon_id: StringName
var _pair_clip: StringName  # idle clip shared with a living partner (pair idles), empty = none
var _variation: IdleVariation  # the idle variation playing now, or null
var _variation_wait := -1.0  # seconds until the next one; below 0 = not waiting
var _variation_time := 0.0
var _variation_row := 0
var _variation_last := -1
var _stowed: BoneAttachment3D  # where the variation put the right-hand weapon, or null
var _stow_from := Transform3D.IDENTITY  # where the weapon's way to or from the bone started
var _stow_time := 0.0
var _stow_back := false
## Gives the fighter an idle variation's eyes go to (the battle sets it), or null.
var idle_foe := Callable()
var _clips := {}  # kind (idle, attack, ...) -> clip name that exists in the model
var _motion: PlaceholderMotion
var _muzzle: Marker3D
var _own_right_holder: Node3D  # the skin's own right-hand weapon, hidden while a run weapon is shown
var _run_weapon_holder: Node3D
var _own_left_holder: Node3D  # the skin's own left-hand weapon
var _weapon_clip := ""  # the playing clip the skin's weapons are shown for (SkinData.weapon_shown_in)
var _trail: WeaponTrail  # the ribbon behind the skin's own right-hand weapon (B23), or null without trail data
var _overlay: StandardMaterial3D
var _anchor_mult := 1.0  # the skin's body_scale: moves every height with the bigger body
var _toon_meshes: Array[MeshInstance3D] = []  # meshes wearing the skin's toon preset (B15)
var _phase_rim := Color.TRANSPARENT  # the edge glow of the boss phase it is in
var _face: FacePlayer  # moves the face bones (blink, expressions); null when the skin has no face data
var _swing_clip := ""  # the clip of the last attack: the face does not blink while it plays
var _once_clip := ""  # the attack clip playing now that is saved as looping: tick() ends it after one round
var _face_meshes: Array[MeshInstance3D] = []  # the toon meshes on a FACE surface: they get the head's direction (B16)
var _head_bone := -1  # index of the preset's head bone in _skeleton, -1 when there is none
var _overlay_base := Color(1, 1, 1, 0)  # the phase tint the hit flash fades back to
var _glow_light: OmniLight3D
var _dissolves := false  # an enemy: its body dissolves after the death clip
var _dissolve := Dissolve.new()
var _defeat_tween: Tween
var _wobble: Tween
var _smooth: MotionSmoothing  # blend times, interpolation, easing, hit-stop (content/animation_map/motion_smoothing.tres)
var _inertia: PoseInertializer  # the clip switch fade (bone helper), or null when off or no skeleton
var _traced: TracedWeapons  # weapons made by magic, made by the first blade cue
var _grip: GripHands  # closes the fingers round a weapon (bone helper), or null
var _changed: ChangedBody  # the look after a change for good, made by the first set_changed(true)
var _steer: WeaponSteer  # holds a big weapon where the move wants it (bone helper), made by the first steer cue
var _worn_look: WornLook  # soot, a crooked hat (bone helper), made by the first wear cue
var _head_look: HeadLook  # turns the head to the other fighter (bone helper), or null without a head bone
var _breath: BreathLayer  # breath and posture on top of the clip (bone helper), or null without the bones for it
var _eye_point: Variant = null  # where the last look_toward() pointed, for the eyes
var _eye_on: CombatantView  # who a `face` cue's look `target` means
var _ultimate_clip := ""  # the ultimate's clip from play_attack(): no head turn while it plays
var _clip_offset := Vector3.ZERO  # where a recorded camera's body offset has put the model (set_clip_offset)
var _defeated := false  # no head turn after play_defeat() until restore_body()
var _warp_clip := ""  # the clip `_warp_keys` maps
var _warp_keys := PackedVector2Array()  # see warp_clip(); empty = the clip plays at its own pace
var _warp_t := 0.0  # seconds since the warped move began, on this fighter's clock
var _readying := false  # in the ready pose or its loop (begin_ready)
var _pose_loop: StringName  # the attack's own waiting loop (SkinData.ready_poses), &"" = the ready_loop one
var _pose_back: StringName  # its link back to the ready_loop one
var _stagger_loop: StringName = &""  # set while the unit is down (begin_stagger): other clips come back to it
var _charge_loop: StringName = &""  # set while a boss holds its wind-up (begin_charge)
var _charge_start: StringName = &""  # the clip that leads into it
var _floor_mark: MeshInstance3D  # the phase's floor sigil, or null
var _queued_switch := false  # a queued clip took over last tick: tell the fade again this tick
## Set by the battle before setup(), for dust and similar bursts.
var fx: EffectsPlayer
var repeat_move: StringName  # the move now playing its repeat look (SkinData.repeat_move_anims), set by the battle
## When true (the game), `_process` runs this fighter's clock every frame. Tests turn it off
## before adding the view to the tree and call `tick()` by hand.
var auto_tick := true

var _shake_peak := 0.0  # metres, the victim jitter at the start of the freeze
var _shake_total := 0.0  # game seconds of the freeze the jitter is spread over
var _shake_time := 0.0  # game seconds of jitter played so far
var _shake_frequency := 25.0  # tune-ok
var _shake_dir := Vector3.RIGHT  # the blow in view space (unit length)
var _shake_offset := Vector3.ZERO  # the jitter now, view space
var _knock := Vector3.ZERO  # the push-back now, view space
var _squash := 0.0  # the squash now (0 = none)
var _tilt := Vector3.ZERO  # the lean away from the blow now: the axis in view space, its length the angle
var _react_tweens: Array[Tween] = []
var _follow := Vector3.ZERO  # how far the body went on into its own blow now, view space
var _follow_tween: Tween
var _gusts: Array[Dictionary] = []  # wind of gust cues on the cloth: {force, seconds, rise, t}
var _brace := 0.0  # how far the body leans away from a coming blow, 0 to 1
var _brace_axis := Vector3.RIGHT
var _brace_tween: Tween
# What a timeline's path, hide and react cues do to the body. All of it is undone by end_body_cues().
var _path: BodyPath  # the way the body is on, or null
var _path_id := 0  # counts the paths, so whoever waits for one knows when another took over
var _path_time := 0.0
var _path_fps := 0
var _path_spin := 0.0  # turns the body has tumbled on its path
var _path_turn := 0.0  # radians the body is turned to the other fighter on its path
var _path_turn_from := 0.0  # the same when the path began
var _path_turn_to := 0.0  # and what it turns to
var _path_from := Vector3.ZERO  # where the body was when the path began (path space, see BodyPath)
var _path_toward := Vector3.FORWARD  # world direction to the other fighter, flat, unit length
var _path_offset := Vector3.ZERO  # world metres the body is away from its place now
var _hidden_parts: Array[Node3D] = []  # what a hide cue hid beside the body (shadow, trail, auras...)
var _cue_hidden := false
var _cue_held: StringName = &""  # launch or knockdown while that reaction is held
var _cue_down: StringName = &""  # the loop a knockdown lies in (a real stagger has _stagger_loop)
var _cue_clip := ""  # the clip of the last react cue

## Clip names tried after the skin's own and the config's, per kind.
const SMOOTHING_PATH := "res://content/animation_map/motion_smoothing.tres"
const HEAD_LOOK_PATH := "res://content/presentation/head_look.tres"
const BREATH_PATH := "res://content/presentation/breath.tres"
## Bone helpers (skeleton modifiers) run in child order under the skeleton. Every helper goes
## through `_add_bone_helper()`, which keeps this order: the clip switch fade (inertialization), breath, look-at, eyes, squash,
## worn things, a steered weapon, closed hands, and the cloth springs last (so cloth reacts to the final body pose)
## with the limit on how fast they turn.
const BONE_HELPER_ORDER: Array[StringName] = [&"inertialization", &"breath", &"look_at", &"eyes", &"squash", &"worn", &"steer", &"grip", &"cloth_pace", &"cloth", &"cloth_limit"]
const BONE_HELPER_META := &"bone_helper"
## A hit-stop count at or below this many seconds is done (float rounding, not a feel number).
const FREEZE_DONE_SECONDS := 0.000001  # tune-ok
const CLIP_ALIASES := {
	&"idle": [&"Idle", &"Idle_Loop", &"Pistol_Idle"],
	&"attack": [&"Sword_Attack", &"Attack", &"Pistol_Shoot"],
	&"hit": [&"Hit_Chest", &"Hit"],
	&"defeat": [&"Death01", &"Death"],
	&"ultimate": [],
}

## Carries the hit reaction (shake, knockback, squash) above the body, so it composes with the
## body's own position and scale (placeholder motion, the skin's body_scale) and with the view's
## own travel and size. Nothing else writes it.
@onready var _reaction: Node3D = %Reaction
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
	_dissolves = not unit.is_party()
	_config = config
	var skin := unit.skin
	_skin = skin
	_holder_id = StringName(unit.data.get("id")) if unit.data != null else &""
	_map = Content.registry.animation_map(_holder_id) if _holder_id != &"" else null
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
			_model.position.y *= _anchor_mult
		else:
			_body.scale = Vector3.ONE * _anchor_mult
		_pick_area.scale = Vector3.ONE * _anchor_mult
		_ring.scale = Vector3.ONE * _anchor_mult
	if skin != null and skin.companion != null and config.companions != null:
		_companion = CompanionView.create(self, skin.companion, config.companions)
		add_child(_companion)  # last: whoever looks for a skeleton in here finds the hero's first


func _setup_model(model: Node3D) -> void:
	var own_scale := _skin.model_scale if _skin != null and _skin.model_scale > 0.0 else _config.model_scale
	model.scale = Vector3.ONE * own_scale
	model.rotation_degrees.y = _config.model_yaw_degrees
	if _skin != null and _skin.model_scene != null:
		model.position.y = -Content.registry.floor_offset(_skin.model_scene.resource_path) * own_scale  # soles on the floor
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
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	_skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	_attach_weapon(model)
	_add_skirt_physics(model)
	if _skin != null and _skin.aura != null and _skeleton != null:
		_aura = AuraFx.new()
		_aura.name = "Aura"
		_body.add_child(_aura)
		_aura.setup(_skin.aura, _skeleton)
	_add_back_glow()
	# Meshes the skin's toon preset covers get the toon shader (no overlay, own flash); the rest keep the overlay.
	_toon_meshes.clear()
	if _skin != null and _skin.toon_preset != null:
		_toon_meshes = ToonLook.apply(model.find_children("*", "MeshInstance3D", true, false), _skin.toon_preset, _skin.recolour)
	_setup_face_shadow()
	_face = FacePlayer.create(model, _skin.lineage_ids() if _skin != null else ([] as Array[StringName]))
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = Color(1, 1, 1, 0)
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		if not _toon_meshes.has(mesh):
			(mesh as MeshInstance3D).material_overlay = _overlay
	_add_close_up(model)
	if _anim != null:
		# One clock for clip and cloth: tick() advances the clip, then the skeleton's helpers.
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if _skeleton != null:
			_skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
		_smooth = load(SMOOTHING_PATH) as MotionSmoothing
		if _smooth != null and _smooth.inertialize and _skeleton != null:
			_inertia = PoseInertializer.new()
			_inertia.name = "ClipSwitchFade"
			_inertia.settings = _smooth
			_add_bone_helper(_skeleton, _inertia, &"inertialization")
		_anim.playback_default_blend_time = _smooth.blend_default if _smooth != null else _config.anim_blend
		_set_blend(&"")
		if _smooth != null:
			for clip_name in _anim.get_animation_list():
				_smooth.smooth_animation(_anim.get_animation(clip_name))
		for kind in [&"idle", &"attack", &"hit", &"defeat", &"ultimate"]:
			_clips[kind] = _resolve_clip(kind)
		_close_round_own_weapon()
		_loop_idle()
		_play_idle()
		_add_head_look()
		_add_eye_gaze()
		_add_breath()
	elif _skin != null and _skin.motion_style != null:
		_motion = PlaceholderMotion.new()
		add_child(_motion)
		_motion.setup(_body, _skin.motion_style)


## The first clip of `kind` the model really has: the skin's name, the
## config's name, then the known aliases. Empty when none fits.
func _resolve_clip(kind: StringName) -> StringName:
	var candidates: Array = []
	if kind == &"idle":
		candidates.append(_pair_clip)
		if _changed != null and _changed.on:
			candidates.append(_changed.look.idle_clip)
		candidates.append(AnimationResolver.resolve(_map, &"idle", _with_weapon({&"holder_id": _holder_id})))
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


## Adds spring-bone physics for the skin's skirt: chains swing, leg capsules push them away.
## Only runs when the skin has skirt_physics and the model has all the named bones.
func _add_skirt_physics(model: Node3D) -> void:
	if _skin == null or _skin.skirt_physics == null:
		return
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	var data := _skin.skirt_physics
	var sim := SpringBoneSimulator3D.new()
	sim.name = "SkirtPhysics"
	_add_bone_helper(skeleton, sim, &"cloth")
	_cloth_sim = sim
	_cloth_time = 0.0
	var chains := data.chains
	sim.setting_count = chains.size()
	for i in chains.size():
		var c: Dictionary = chains[i]
		if skeleton.find_bone(c["root"]) < 0 or skeleton.find_bone(c["end"]) < 0:
			push_warning("skirt physics: bone missing for chain %s" % c["root"])
			continue
		sim.set_root_bone_name(i, c["root"])
		sim.set_end_bone_name(i, c["end"])
		sim.set_extend_end_bone(i, data.tip_length(c) > 0.0)
		if data.tip_length(c) > 0.0:
			sim.set_end_bone_length(i, data.tip_length(c))
		sim.set_radius(i, c["radius"])
		if not c.get("collide", true):
			sim.set_enable_all_child_collisions(i, false)
		sim.set_stiffness(i, c["stiffness"])
		sim.set_drag(i, c["drag"])
		sim.set_gravity(i, c["gravity"])
		sim.set_gravity_direction(i, data.gravity_direction)
		if data.tip_length(c) > 0.0:
			sim.set_end_bone_direction(i, SkirtPhysicsData.DIRECTIONS.get(data.tip_direction(c), SpringBoneSimulator3D.BONE_DIRECTION_FROM_PARENT))
		if data.center == &"character":
			# Swing relative to the model, so a dash of the whole body does not whip the cloth.
			sim.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_NODE)
			sim.set_center_node(i, sim.get_path_to(model))
		else:
			sim.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_WORLD_ORIGIN)
	sim.external_force = data.wind
	for c in data.colliders:
		if skeleton.find_bone(c["bone"]) < 0:
			continue
		var cap := SpringBoneCollisionCapsule3D.new()
		cap.name = "Collider_" + String(c["bone"])
		sim.add_child(cap)
		cap.bone_name = c["bone"]
		cap.radius = c["radius"]
		cap.height = c["height"]
		cap.position_offset = c["offset"]
	_cloth_pace = null
	if data.reference_rate > 0.0:
		_cloth_pace = ClothPace.create(sim, data, model if data.center == &"character" else null)
		_add_bone_helper(skeleton, _cloth_pace, &"cloth_pace")
	_cloth_limit = _make_cloth_limit(skeleton, data) if data.max_turn_speed > 0.0 else null


## The limit on how fast a bone of the cloth may turn, after the springs.
func _make_cloth_limit(skeleton: Skeleton3D, data: SkirtPhysicsData) -> LimitAngularVelocityModifier3D:
	var limit := LimitAngularVelocityModifier3D.new()
	limit.name = "ClothTurnLimit"
	limit.max_angular_velocity = deg_to_rad(data.max_turn_speed)
	_add_bone_helper(skeleton, limit, &"cloth_limit")
	limit.chain_count = data.chains.size()
	for i in data.chains.size():
		if skeleton.find_bone(data.chains[i]["root"]) >= 0 and skeleton.find_bone(data.chains[i]["end"]) >= 0:
			limit.set_root_bone_name(i, data.chains[i]["root"])
			limit.set_end_bone_name(i, data.chains[i]["end"])
	return limit


## The cloth starts again from the pose of the clip: a teleport must not fling it.
func _reset_cloth() -> void:
	if _cloth_sim != null:
		_cloth_sim.reset()
	if _cloth_pace != null:
		_cloth_pace.reset()
	if _cloth_limit != null:
		_cloth_limit.reset()


## Adds a bone helper (a skeleton modifier) of `kind` (one of BONE_HELPER_ORDER) under `skeleton`,
## before the first helper that must run after it, so the order holds whatever is added first.
func _add_bone_helper(skeleton: Skeleton3D, helper: SkeletonModifier3D, kind: StringName) -> void:
	var rank := BONE_HELPER_ORDER.find(kind)
	assert(rank >= 0, "unknown bone helper kind " + String(kind))
	helper.set_meta(BONE_HELPER_META, kind)
	var before := -1
	for child in skeleton.get_children():
		if child is SkeletonModifier3D and child.has_meta(BONE_HELPER_META) \
				and BONE_HELPER_ORDER.find(child.get_meta(BONE_HELPER_META)) > rank:
			before = child.get_index()
			break
	skeleton.add_child(helper)
	if before >= 0:
		skeleton.move_child(helper, before)


## Adds the head turn when the model has a skeleton with a head bone; others are left alone.
func _add_head_look() -> void:
	var cfg := Content.registry.find(&"HeadLookConfig", &"head_look") as HeadLookConfig  # fresh after F9
	if cfg == null:
		cfg = load(HEAD_LOOK_PATH) as HeadLookConfig  # no registry
	if cfg == null or _skeleton == null:
		return
	var bone := HeadLook.head_bone_in(_skeleton, cfg)
	if bone < 0:
		return
	_head_look = HeadLook.new()
	_head_look.name = "HeadLook"
	_head_look.settings = cfg
	_head_look.view = self
	_head_look.bone = bone
	_add_bone_helper(_skeleton, _head_look, &"look_at")


## Adds breath and posture when the skeleton has the bones for it; others are left alone.
func _add_breath() -> void:
	var breath := Content.registry.find(&"BreathData", &"breath") as BreathData  # fresh after F9
	if breath == null:
		breath = load(BREATH_PATH) as BreathData  # no registry
	if breath == null or _skeleton == null:
		return
	_breath = BreathLayer.create(_skeleton, breath, _skin.lineage_ids() if _skin != null else ([] as Array[StringName]), key)
	if _breath != null:
		_add_bone_helper(_skeleton, _breath, &"breath")


## Tells the breath which clip the body plays, and whether he waits in it (an idle, a stagger or ready loop).
func _tell_breath() -> void:
	var clip := _anim.current_animation
	_breath.alive = not _defeated
	_breath.plays(clip, _anim.current_animation_position if not clip.is_empty() else 0.0,
			_variation != null or (not clip.is_empty() and _anim.get_animation(clip).loop_mode != Animation.LOOP_NONE))


## Adds the close-up look (brows through the fringe, the face's own light) when the model has a face for it.
func _add_close_up(model: Node3D) -> void:
	var close := FaceCloseUp.create(_config.close_up, _skin, model, _skeleton)
	if close == null:
		return
	close.head_turn = func() -> Basis: return _head_look.world_turn() if _head_look != null else Basis.IDENTITY
	model.add_child(close)


## Adds the eyes' helper when the face has gaze data and the model its eye bones.
func _add_eye_gaze() -> void:
	if _face == null or _skeleton == null:
		return
	var gaze := EyeGaze.create(_face, _skeleton)
	if gaze == null:
		return
	gaze.target = _eyes_target
	_add_bone_helper(_skeleton, gaze, &"eyes")


## The world point the eyes mean by `target`: the fighter a cue named, else the one last looked at, or null.
func _eyes_target() -> Variant:
	if is_instance_valid(_eye_on):
		return _eye_on.head_position(_eye_on.chest_position())
	return _eye_point


## Who the eyes' look `target` means from now on.
func eyes_on(other: CombatantView) -> void:
	_eye_on = other if other != self else null


## Turns the head gently toward the world point `point` (another fighter's chest), then eases back.
## Ignored during an ultimate, while staggered, in the ready pose, after defeat and without a head bone.
func look_toward(point: Vector3) -> void:
	_eye_point = point
	if _head_look == null or _defeated or _readying or _held_loop() != &"":
		return
	if _ultimate_clip != "" and _anim.current_animation == _ultimate_clip:
		return
	_head_look.look(point)


## A `look` cue: the head follows what `thing` gives (a world point or null) for `seconds`. Same exceptions.
func notice(thing: Callable, seconds: float) -> void:
	if _head_look != null and not _defeated and _held_loop() == &"":
		_head_look.follow(thing, seconds)


## A `wear` cue: soot on the face or a crooked hat (TimelineCue.WORN). `times`: seconds to come, to stay, to go.
## False when this body has nothing to wear it on: no head bone, or its skin names no such meshes or bones.
func wear(look: StringName, times: Vector3) -> bool:
	if _defeated or _config == null or _config.body_cues == null:
		return true
	if _head_look == null or _skin == null:
		return false
	if _worn_look == null:
		_worn_look = WornLook.new()
		_worn_look.name = "WornLook"
		_worn_look.settings = _config.body_cues
		_worn_look.head = _head_look.bone
		_add_bone_helper(_skeleton, _worn_look, &"worn")
	_worn_look.soot_meshes = _skin.soot_meshes
	_worn_look.hat_bones = _skin.hat_bones
	if not _worn_look.can_wear(look):
		return false
	_worn_look.wear(look, times)
	return true


## A `steer` cue: the big weapon in the hand the holds name (WeaponHolds.hand) goes where `path` says, on this fighter's own clock (WeaponSteer).
## False when this body has no weapon to steer, or its skin no holds.
func steer_weapon(path: SteerPath, fps: float) -> bool:
	var left := _skin != null and _skin.weapon_holds != null and _skin.weapon_holds.hand == WeaponHolds.Hand.LEFT
	if _defeated or (not left and _run_weapon_holder != null and is_instance_valid(_run_weapon_holder)):
		return true  # a weapon of the run is in the hand instead
	var holder := _own_left_holder if left else _own_right_holder
	if _skin == null or _skin.weapon_holds == null or _skeleton == null or not is_instance_valid(holder):
		return false
	if _steer == null:
		var steer := WeaponSteer.new()
		steer.name = "WeaponSteer"
		_add_bone_helper(_skeleton, steer, &"steer")
		var hand := _skeleton.find_bone((holder as BoneAttachment3D).bone_name)
		if not steer.take(_skin.weapon_holds, holder.get_child(0) as Node3D, hand):
			steer.queue_free()
			return false
		_steer = steer
	_steer.steer(path, fps, home_position.y)
	return true


## A `blade` cue: the weapons of the skin's traced_pair are drawn in light into the hands, or break there
## (TracedWeapons.VERBS). `seconds` 0 = the look's own time. False when this body has no such weapon.
func play_blades(verb: StringName, seconds: float) -> bool:
	if _defeated:
		return true
	if _skin == null or _skin.traced_pair == null or _skeleton == null:
		return false
	if _traced == null:
		_make_traced()
	var known := _traced.play(verb, seconds)
	_make_room_for_traced()
	return known


func _make_traced() -> void:
	_traced = TracedWeapons.new()
	_traced.name = "TracedWeapons"
	add_child(_traced)
	_traced.setup(_skin.traced_pair, _skeleton)
	if _grip == null:
		_grip = _make_grip()
	_traced.grip = _grip
	if _own_right_holder != null:
		_traced.other_weapon = [TracedWeapons.Hand.RIGHT]


## Null when the skin names no closed hand, or the model does not have it.
func _make_grip() -> GripHands:
	var clip := _skin.traced_pair.grip_clip
	if clip == &"" or _anim == null or not _anim.has_animation(clip):
		return null
	var grip := GripHands.new()
	grip.name = "GripHands"
	if grip.learn(_skeleton, _anim.get_animation(clip), _skin.traced_pair.grip_clip_second):
		_add_bone_helper(_skeleton, grip, &"grip")
		return grip
	grip.free()
	return null


## A fighter that makes weapons by magic and also has one of its own keeps its fingers round that one.
func _close_round_own_weapon() -> void:
	if _skin == null or _skin.traced_pair == null or _own_right_holder == null:
		return
	_grip = _make_grip()
	if _grip != null:
		_grip.close(TracedWeapons.Hand.RIGHT, true, _skin.traced_pair.look.grip_seconds)
		_grip.snap()


## The weapon that is in the right hand anyway (the run's placeholder, or else the skin's own) steps aside while a traced one
## is there, and is back when that one goes.
func _make_room_for_traced() -> void:
	var free := not _traced.bare and not _traced.holds(TracedWeapons.Hand.RIGHT)
	if _run_weapon_holder != null and is_instance_valid(_run_weapon_holder):
		_run_weapon_holder.visible = free
	elif _own_right_holder != null and is_instance_valid(_own_right_holder) and _skin.weapon_shown_in.is_empty():
		_own_right_holder.visible = free


## A move changed this fighter for good, or not any more: the skin's `changed_look` (waiting clip, light on the arm and the
## weapon). `instant` = without the light running out, for a fighter that comes to the field already changed. It stays through
## moves, defeat and revival. A skin without the look ignores it.
func set_changed(on: bool, instant := false) -> void:
	if _skin == null or _skin.changed_look == null or _model == null or (_changed == null and not on):
		return
	if _changed == null:
		var weapon: Array[MeshInstance3D] = []
		if _own_right_holder != null:
			weapon.assign(_own_right_holder.find_children("*", "MeshInstance3D", true, false))
		_changed = ChangedBody.new(_skin.changed_look, _toon_meshes, weapon)
	_changed.set_on(on, instant)
	_change_idle()


func is_changed() -> bool:
	return _changed != null and _changed.on


## A `circuits` cue: the light of the changed look flares. Nothing on a fighter that has not changed.
func flare_circuits(amount: float, seconds: float) -> void:
	if _changed != null:
		_changed.flare(amount, seconds)


func _release_look() -> void:
	if _head_look != null:
		_head_look.release()


## Puts the skin's weapons into the hands (bone attachments), if the model has the bones.
## The muzzle comes from the first held weapon that has a Marker3D named Muzzle.
func _attach_weapon(model: Node3D) -> void:
	if _skin == null:
		return
	var skeletons := model.find_children("*", "Skeleton3D", true, false)  # any node name
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	_own_right_holder = _hold(skeleton, _skin.weapon_scene, [&"hand_r", &"RightHand"], _skin.weapon_offset, _skin.weapon_rotation_degrees)
	_setup_trail()
	_own_left_holder = _hold(skeleton, _skin.offhand_weapon_scene, [&"hand_l", &"LeftHand"], _skin.offhand_weapon_offset, _skin.offhand_weapon_rotation_degrees)
	_update_weapon_visibility()


## A skin with weapon_shown_in holds its own weapons only while the clip of such a move plays.
## Skins without it are left alone. A run weapon keeps replacing the right-hand one.
func _update_weapon_visibility() -> void:
	if _skin == null or _skin.weapon_shown_in.is_empty():
		return
	var shown := not _weapon_clip.is_empty() and _anim != null and _anim.current_animation == _weapon_clip
	if _own_right_holder != null and is_instance_valid(_own_right_holder):
		_own_right_holder.visible = shown and _run_weapon_holder == null
	if _own_left_holder != null and is_instance_valid(_own_left_holder):
		_own_left_holder.visible = shown


## Draws the skin's mesh_shown_in meshes only while one of their clips plays.
func _update_prop_meshes() -> void:
	if _skin == null or _model == null:
		return
	for mesh_name in _skin.mesh_shown_in:
		var mesh := _model.find_child(String(mesh_name), true, false) as Node3D
		if mesh != null:
			mesh.visible = _anim != null and _skin.mesh_shown_in[mesh_name].has(StringName(_anim.current_animation))


## An attack clip has just started: the skin's weapons show with it when its move kind asks for them.
func _show_weapons_for(kind: MoveData.Kind, clip: StringName) -> void:
	if _skin == null or _skin.weapon_shown_in.is_empty():
		return
	_weapon_clip = String(clip) if _skin.weapon_shown_in.has(kind) else ""
	_update_weapon_visibility()


## Builds the weapon ribbon when the skin has trail data and a held weapon (B23).
func _setup_trail() -> void:
	if _trail != null:
		_trail.queue_free()
		_trail = null
	if _skin == null or _skin.weapon_trail == null or _own_right_holder == null or _own_right_holder.get_child_count() == 0:
		return
	_trail = WeaponTrail.new()
	_trail.name = "WeaponTrail"
	add_child(_trail)
	_trail.setup(_skin.weapon_trail, _own_right_holder.get_child(0) as Node3D)
	_trail.warm_up()


## A move's trail cue: the ribbon behind the held weapon on or off. Heroes without trail data ignore it.
func set_trail(on: bool) -> void:
	if _trail != null:
		_trail.set_emitting(on)


## False for a capsule, which has no clips at all.
func has_clips() -> bool:
	return _anim != null


func has_trail() -> bool:
	return _trail != null


func _hold(skeleton: Skeleton3D, scene: PackedScene, bones: Array, offset: Vector3, rotation_deg: Vector3) -> Node3D:
	if scene == null:
		return null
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
		return holder
	return null


## Shows the weapon the player equipped (from the run) in the right hand as a simple placeholder shape
## of its class, replacing the skin's own right-hand weapon. null shows the skin's own again.
## Fails soft: no model, no skeleton, no hand bone or no look for the class means nothing is shown.
## Call after setup() and after the view is in the tree.
func set_run_weapon(weapon: OwnedWeapon, looks: WeaponLookConfig) -> void:
	var had_weapon := _weapon_id
	_weapon_class = weapon.data.weapon_class if weapon != null and weapon.data != null else &""
	_weapon_id = weapon.data.id if weapon != null and weapon.data != null else &""
	if _weapon_id != had_weapon and _anim != null and _clips.has(&"idle"):
		_clips[&"idle"] = _resolve_clip(&"idle")  # an idle rule may depend on the weapon
		_play_idle()
	if _run_weapon_holder != null and is_instance_valid(_run_weapon_holder):
		_run_weapon_holder.queue_free()
	_run_weapon_holder = null
	if _own_right_holder != null and is_instance_valid(_own_right_holder):
		_own_right_holder.visible = true
		_update_weapon_visibility()
	if weapon == null or weapon.data == null or looks == null or _model == null or not is_inside_tree():
		return
	var look := looks.look_for(weapon.data.weapon_class)
	var skeletons := _model.find_children("*", "Skeleton3D", true, false)
	if look == null or skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	var bones: Array = []
	if _skin != null and _skin.hand_bone != &"":
		bones.append(_skin.hand_bone)
	bones.append_array(looks.fallback_hand_bones)
	for bone in bones:
		var idx := skeleton.find_bone(bone)
		if idx < 0:
			continue
		var holder := BoneAttachment3D.new()
		holder.name = "RunWeapon"
		holder.bone_name = bone
		skeleton.add_child(holder)
		var root := Node3D.new()
		holder.add_child(root)
		# Undo the scale of the skeleton and model so the weapon is as big as the look says (view space).
		var in_view := global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_pose(idx)
		var bone_scale := in_view.basis.get_scale()
		var grow := 1.0 + looks.rank_size_growth * maxf(weapon.rank - 1, 0)
		root.scale = Vector3(grow / maxf(bone_scale.x, 0.0001), grow / maxf(bone_scale.y, 0.0001), grow / maxf(bone_scale.z, 0.0001))  # tune-ok
		if _skin != null:
			root.position = _skin.hand_weapon_offset
			root.rotation_degrees = _skin.hand_weapon_rotation_degrees
			_build_weapon_parts(root, look)
		_run_weapon_holder = holder
		if _own_right_holder != null and is_instance_valid(_own_right_holder):
			_own_right_holder.visible = false
		return


func _build_weapon_parts(parent: Node3D, look: WeaponClassLook) -> void:
	for i in look.part_count():
		var mesh: Mesh
		var size := look.sizes[i]
		match look.shapes[i]:
			WeaponClassLook.Shape.CYLINDER:
				var c := CylinderMesh.new()
				c.top_radius = size.x
				c.bottom_radius = size.x
				c.height = size.y
				mesh = c
			WeaponClassLook.Shape.SPHERE:
				var sp := SphereMesh.new()
				sp.radius = size.x
				sp.height = size.x * 2.0  # tune-ok
				mesh = sp
			_:
				var b := BoxMesh.new()
				b.size = size
				mesh = b
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.position = look.offsets[i]
		part.rotation_degrees = look.rotations_degrees[i]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = look.colors[i]
		part.material_override = mat
		parent.add_child(part)


func _loop_idle() -> void:
	if _clips.get(&"idle", &"") != &"":
		_anim.get_animation(_clips[&"idle"]).loop_mode = Animation.LOOP_LINEAR


## Pair idles: the clip (`library/clip`) this unit plays while its partner is on the field, or
## empty for the normal idle. A clip the model lacks falls back to the normal idle. When the
## idle changes it restarts at once, unless an attack or hit clip is playing (that one finishes,
## then the new idle is queued behind it).
func set_pair_idle(clip: StringName) -> void:
	if clip == _pair_clip or _anim == null:
		return
	_pair_clip = clip
	_change_idle()


## Works out the waiting clip again: at once when the old one plays, else behind the clip that plays now.
func _change_idle() -> void:
	if _anim == null:
		return
	var old: StringName = _clips.get(&"idle", &"")
	var new := _resolve_clip(&"idle")
	_clips[&"idle"] = new
	_loop_idle()
	if new == old:
		return
	if _anim.current_animation == String(old):
		_play_idle()
	elif _anim.get_queue().has(old):
		var waiting := _anim.get_queue()
		_anim.clear_queue()
		for clip in waiting:
			_anim.queue(new if clip == old else clip)


func _has_clip(kind: StringName) -> bool:
	return _anim != null and _clips.get(kind, &"") != &""


## Plays `variation` now, if the fighter stands in its idle and has the clip. True when it started.
func play_idle_variation(variation: IdleVariation) -> bool:
	if not _is_waiting() or variation == null or not _anim.has_animation(variation.clip):
		return false
	_variation = variation
	_variation_time = 0.0
	_variation_row = 0
	_anim.get_animation(variation.clip).loop_mode = Animation.LOOP_NONE
	_set_blend(&"idle")
	_anim.play(variation.clip)
	_anim.queue(_clips[&"idle"])
	_switch_started()
	return true


func _is_waiting() -> bool:
	return _has_clip(&"idle") and _variation == null and not _defeated and not _readying and _held_loop() == &"" \
		and _anim.current_animation == String(_clips[&"idle"])


## Starts an idle variation when its time has come, and drives the face and weapon of the one playing.
func _tick_idle_variation(step: float) -> void:
	if _variation != null:
		if _anim.current_animation != String(_variation.clip):
			_end_idle_variation()
		else:
			_variation_time += step
			_drive_idle_variation(step)
		return
	if _skin == null or _skin.idle_variations.is_empty() or not _is_waiting():
		_variation_wait = -1.0
		return
	if _variation_wait < 0.0:
		_variation_wait = randf_range(_skin.idle_variation_every.x, _skin.idle_variation_every.y)
	_variation_wait -= step
	if _variation_wait > 0.0:
		return
	_variation_wait = -1.0
	var count := _skin.idle_variations.size()
	var pick := randi() % count
	if pick == _variation_last:
		pick = (pick + 1) % count  # not the same one twice in a row
	_variation_last = pick
	play_idle_variation(_skin.idle_variations[pick])


func _drive_idle_variation(step: float) -> void:
	var rows := _variation.face_rows()
	while _variation_row < rows.size() and _variation_time >= rows[_variation_row][0]:
		var row: Array = rows[_variation_row]
		_variation_row += 1
		if _face != null:
			if idle_foe.is_valid():
				eyes_on(idle_foe.call())
			_face.hold(row[1], false, 1.0, row[2])  # tune-ok
	if _variation.weapon_bone == &"" or not is_instance_valid(_own_right_holder):
		return
	var away := _variation_time >= _variation.weapon_from and _variation_time < _variation.weapon_until
	if away and _stowed == null:
		_stow_weapon()
	if _stowed == null:
		return
	if not away and not _stow_back and _variation_time >= _variation.weapon_until:
		_stow_back = true
		_stow_time = 0.0
		var weapon := _stowed.get_child(0) as Node3D
		weapon.reparent(_own_right_holder, true)
		_stow_from = weapon.transform
	_stow_time += step
	var held := _stow_back
	var parent: Node = _own_right_holder if held else _stowed
	if parent.get_child_count() == 0:
		return  # back in the hand for good
	var goal := _weapon_place(_skin.weapon_offset, _skin.weapon_rotation_degrees) if held \
		else _weapon_place(_variation.weapon_offset, _variation.weapon_rotation_degrees)
	var share := 1.0 if _variation.weapon_move_seconds <= 0.0 else clampf(_stow_time / _variation.weapon_move_seconds, 0.0, 1.0)
	var node := parent.get_child(0) as Node3D
	var at := _stow_from.interpolate_with(goal, smoothstep(0.0, 1.0, share))
	node.transform = at


func _weapon_place(offset: Vector3, degrees: Vector3) -> Transform3D:
	var basis_of := Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z)))
	return Transform3D(basis_of, offset)


func _stow_weapon() -> void:
	var bone := _skeleton.find_bone(_variation.weapon_bone) if _skeleton != null else -1
	if bone < 0 or _own_right_holder.get_child_count() == 0:
		return
	_stowed = BoneAttachment3D.new()
	_stowed.name = "StowedWeapon"
	_stowed.bone_name = _variation.weapon_bone
	_skeleton.add_child(_stowed)
	_stowed.transform = _skeleton.get_bone_global_pose(bone)  # in place before the weapon moves over
	var weapon := _own_right_holder.get_child(0) as Node3D
	weapon.reparent(_stowed, true)
	_stow_from = weapon.transform
	_stow_time = 0.0
	_stow_back = false


## The weapon back in the hand and the face back to normal. No-op without a variation.
func _end_idle_variation() -> void:
	if _variation == null:
		return
	_variation = null
	_stow_back = false
	if is_instance_valid(_stowed):
		if _stowed.get_child_count() > 0:
			var weapon := _stowed.get_child(0) as Node3D
			weapon.reparent(_own_right_holder, false)
		_stowed.queue_free()
		_stowed = null
	if is_instance_valid(_own_right_holder) and _own_right_holder.get_child_count() > 0:
		(_own_right_holder.get_child(0) as Node3D).transform = _weapon_place(_skin.weapon_offset, _skin.weapon_rotation_degrees)
	release_face()


func _play_idle() -> void:
	_end_idle_variation()
	_readying = false
	if _held_loop() != &"":
		_anim.play(_held_loop())
		_switch_started()
	elif _has_clip(&"idle"):
		_anim.play(_clips[&"idle"])
		_switch_started()


## One-shot clip, then back to idle. No-op for capsules.
func _play_once(kind: StringName) -> void:
	if not _has_clip(kind):
		return
	_play_clip(_clips[kind], kind)


func _play_clip(clip: StringName, kind: StringName = &"attack", then: StringName = &"") -> void:
	_end_idle_variation()
	_warp_keys = PackedVector2Array()  # any new clip plays at its own pace
	_once_clip = ""  # play_attack() sets it again for its own clip
	_readying = false
	# No stop() here: in Godot 4.8 it switches the old clip off, and play() then has nothing to
	# blend from, so every clip snapped in. play() clears the old queue by itself.
	var again := _anim.current_animation == String(clip)
	_set_blend(kind)
	_anim.play(clip)
	if again:
		_anim.seek(0.0, false)  # play() on the playing clip does nothing: restart it (still blends)
	_switch_started()
	if then != &"":
		_anim.queue(then)  # a stagger: the loop clip follows, not the idle
	elif _held_loop() != &"":
		_set_blend(&"idle")
		_anim.queue(_held_loop())  # down or charging: other clips come back to the loop
	elif _has_clip(&"idle"):
		_set_blend(&"idle")  # the settle back to idle
		var recover := _existing_clip(_skin.recover_clip(clip)) if _skin != null else &""
		if recover != &"":
			_anim.get_animation(recover).loop_mode = Animation.LOOP_NONE
			_anim.queue(recover)
		_anim.queue(_clips[&"idle"])


## Plays the clip that has just started on a time map instead of at its own pace (MoveTimeline
## `fit_clip`). Each key is (seconds since the move began, seconds into the clip), in time order; two
## keys at the same time are a jump in the clip, which the clip switch fade smooths. After the last
## key the clip runs at its own pace. No-op when `clip` is not the playing one.
func warp_clip(clip: StringName, keys: PackedVector2Array) -> void:
	if _anim == null or _anim.current_animation != String(clip) or keys.size() < 2:  # tune-ok
		return
	_warp_clip = String(clip)
	_warp_keys = keys
	_warp_t = 0.0
	_anim.seek(keys[0].y, false)


## Seconds since the warped move began, or INF once its clip has ended or was replaced.
func warp_time(clip: StringName) -> float:
	if _warp_keys.is_empty() or _anim == null or _anim.current_animation != String(clip):
		return INF
	return _warp_t


## The second of the clip a warp shows `t` seconds into the move.
static func warp_at(keys: PackedVector2Array, t: float) -> float:
	for i in range(1, keys.size()):
		if t < keys[i].x:
			var a := keys[i - 1]
			return lerpf(a.y, keys[i].y, clampf((t - a.x) / (keys[i].x - a.x), 0.0, 1.0))
	var last := keys[keys.size() - 1]
	return last.y + (t - last.x)


func _advance_warped(step: float) -> void:
	var t := _warp_t + step
	var to := warp_at(_warp_keys, t)
	var jumped := false
	for i in range(1, _warp_keys.size()):
		if _warp_keys[i].x == _warp_keys[i - 1].x and _warp_t < _warp_keys[i].x and t >= _warp_keys[i].x:
			jumped = true
	_warp_t = t
	if jumped:
		_anim.seek(to, false)
		_switch_started()
		_anim.advance(0.0)
	else:
		_anim.advance(maxf(to - _anim.current_animation_position, 0.0))


## Sets the blend time the next clip change uses, from the transition kind (data, not code).
## With the clip switch fade on, every switch is instant and the fade smooths it instead.
func _set_blend(kind: StringName) -> void:
	if _anim != null and _smooth != null:
		_anim.playback_default_blend_time = 0.0 if _inertia != null else _smooth.blend_for(kind)


## Tells the clip switch fade that the AnimationPlayer just changed clips. `settle` = a queued
## clip took over by itself (the idle or a recover clip after a move, a ready or stagger loop).
func _switch_started(settle := false) -> void:
	if not settle:
		_queued_switch = false  # a new clip (a hit, say) replaced the idle handover: no settle fade
	_update_weapon_visibility()
	_update_prop_meshes()
	if _inertia != null:
		_inertia.switch_started(settle)


## Kill callback: plays `clip` (`library/clip`) once, then back to idle. Returns a Tween that
## finishes when the clip does, or null when the model lacks the clip (nothing happens).
func play_callback(clip: StringName) -> Tween:
	if _existing_clip(clip) == &"":
		return null
	_anim.get_animation(clip).loop_mode = Animation.LOOP_NONE
	_play_clip(clip)
	var tween := create_tween()
	tween.tween_interval(_anim.get_animation(clip).length)
	return tween


## Plays `clip` (`library/clip`) once right away, then back to idle: a timeline `clip` cue (an
## ultimate's wind-up, then its body clip). During an ultimate the new clip counts as the ultimate's (no
## head turn, the weapons stay out). False when the model lacks the clip.
## `pace` above 0 = how fast it runs (1 = its own speed); for the clip that is already playing only the pace changes.
func play_now(clip: StringName, pace: float = 0.0) -> bool:
	if _existing_clip(clip) == &"":
		return false
	if pace > 0.0 and _anim.current_animation == String(clip):
		_set_pace(pace)
		return true
	_anim.get_animation(clip).loop_mode = Animation.LOOP_NONE
	if not _weapon_clip.is_empty():
		_weapon_clip = String(clip)
	if not _ultimate_clip.is_empty():
		_ultimate_clip = String(clip)
	_play_clip(clip)
	if pace > 0.0:
		_set_pace(pace)
	_update_weapon_visibility()
	return true


## The playing clip goes on from where it is at `pace` times its own speed; what is queued behind it stays.
func _set_pace(pace: float) -> void:
	var rest := _anim.get_queue()
	_anim.play(_anim.current_animation, 0.0, pace)
	_anim.clear_queue()
	for next in rest:
		_anim.queue(next)


## The model's transform in the world: the space a recorded camera (CameraTrack) is in. The view's own
## when there is no model.
func model_frame() -> Transform3D:
	return _model.global_transform if _model != null else global_transform


## The clip that just started shows its first pose at once, without the clip switch fade (CameraTrack.body_cuts).
func cut_to_clip() -> void:
	if _inertia != null:
		_inertia.cut()


## Moves the model by `offset` in its own space (a recorded camera's body offset: Star Rail moves or hides
## the whole body with a bone our clips drop). Vector3.ZERO puts it back.
func set_clip_offset(offset: Vector3) -> void:
	if _model == null or offset.is_equal_approx(_clip_offset):
		return
	_model.position += _model.basis * (offset - _clip_offset)
	_clip_offset = offset


## Plays the attack clip: the skin's own clip for this move and hit when it has
## one, else the plain attack (or ultimate) clip. Returns the clip name that plays
## (empty for capsules and models without one), so the battle can look up its hit marks.
func play_attack(ultimate := false, move_id: StringName = &"", hit_index := 0, move: MoveData = null) -> StringName:
	_stagger_loop = &""  # a unit that attacks is not down
	_charge_loop = &""  # and its wind-up is over
	if _motion != null:
		_motion.attack()
	if _face != null:
		_face.on_moment(&"ultimate" if ultimate else &"attack")
	var clip := _play_attack_clip(ultimate, move_id, hit_index, move)
	_swing_clip = String(clip)
	_once_clip = String(clip) if clip != &"" and _anim.has_animation(clip) and _anim.get_animation(clip).loop_mode != Animation.LOOP_NONE else ""
	_ultimate_clip = String(clip) if ultimate else ""
	if ultimate:
		_release_look()
	var fallback_kind := MoveData.Kind.ULTIMATE if ultimate else MoveData.Kind.BASIC
	_show_weapons_for(move.kind if move != null else fallback_kind, clip)
	return clip


func _play_attack_clip(ultimate: bool, move_id: StringName, hit_index: int, move: MoveData) -> StringName:
	var mapped := _mapped_attack_clip(ultimate, move_id, move)
	if mapped != &"":
		_play_clip(mapped)
		return mapped
	if _anim != null and _skin != null and move_id != &"":
		var own := _skin.move_clip(move_id, hit_index, move_id == repeat_move)
		if own != &"" and _anim.has_animation(own):
			_play_clip(own)
			return own
	var kind := &"ultimate" if ultimate else &"attack"
	_play_once(kind)
	return _clips.get(kind, &"") if _has_clip(kind) else &""


## The character id the animation map and hit marks are looked up by.
func holder_id() -> StringName:
	return _holder_id


## Seconds into `clip` while it is the playing clip, else INF (it ended or was replaced).
func clip_position(clip: StringName) -> float:
	if _anim == null or _anim.current_animation != String(clip):
		return INF
	return _anim.current_animation_position


## The clip the running ultimate has on this unit (a timeline `clip` cue changes it), &"" for none.
func ultimate_clip() -> StringName:
	return StringName(_ultimate_clip)


## Length of `clip` in seconds, 0 when the model lacks it.
func clip_length(clip: StringName) -> float:
	return _anim.get_animation(clip).length if _existing_clip(clip) != &"" else 0.0


## Seconds into `clip` where it hands over to what follows: the skin's end for it (SkinData.clip_ends),
## else its length. 0 when the model lacks it.
func clip_end(clip: StringName) -> float:
	var length := clip_length(clip)
	var end := _skin.clip_end(clip) if _skin != null else 0.0
	return minf(end, length) if end > 0.0 else length


## At the skin's end for the playing clip (SkinData.clip_ends), the queued clip (recover, idle, a loop)
## takes over as if the clip had run out: tick() then tells the clip switch fade, like any queued switch.
func _end_clip_early() -> void:
	var playing := StringName(_anim.current_animation)
	if _skin == null or playing == &"":
		return
	var end := _skin.clip_end(playing)
	if end <= 0.0 or _anim.current_animation_position < end:
		return
	_play_queued()


## An attack clip saved as looping (Sonic's run) plays one round: just before this `step` would start it
## over, what is queued behind it takes over. The shared clip keeps its loop mode, so a run stays a run.
func _end_looping_attack(step: float) -> void:
	if _once_clip == "":
		return
	if _anim.current_animation != _once_clip:
		_once_clip = ""  # another clip replaced it
	elif _anim.current_animation_position + step * _anim.get_playing_speed() >= _anim.current_animation_length:
		_once_clip = ""
		_play_queued()


## The queued clips take over now. With nothing queued the playing clip stays.
func _play_queued() -> void:
	var rest := _anim.get_queue()
	if rest.is_empty():
		return  # nothing follows: the clip plays out
	_anim.clear_queue()
	_anim.play(rest[0])
	for i in range(1, rest.size()):
		_anim.queue(rest[i])


## The animation map's clip for an attack, when the map has a rule that matches and the model has the clip.
func _mapped_attack_clip(ultimate: bool, move_id: StringName, move: MoveData) -> StringName:
	var slot: StringName = AnimationResolver.slot_for_kind(move.kind) if move != null else (&"ultimate" if ultimate else &"")
	if _map == null or _anim == null or slot == &"":
		return &""
	var ctx := {&"move_id": move_id, &"move_kind": slot, &"holder_id": _holder_id, &"attacker_id": _holder_id}
	_with_weapon(ctx)
	if move != null:
		ctx[&"delivery"] = move.delivery_name()
	return _existing_clip(AnimationResolver.resolve(_map, slot, ctx))


## Adds the held weapon's keys to `ctx` unless the caller already set them. Returns `ctx`.
func _with_weapon(ctx: Dictionary) -> Dictionary:
	if not ctx.has(&"weapon_class"):
		ctx[&"weapon_class"] = _weapon_class
	if not ctx.has(&"weapon_id"):
		ctx[&"weapon_id"] = _weapon_id
	return ctx


## `clip` when this model has it, else an empty name.
func _existing_clip(clip: StringName) -> StringName:
	return clip if clip != &"" and _anim != null and _anim.has_animation(clip) else &""


## The clip a hit of `tier` (FeedbackLibrary.Tier) plays: the skin's own light_hit or heavy_hit moment
## (every tier above LIGHT counts as heavy), else the animation map's hit rule, else empty (the old hit clip).
## `hit_info` is AnimationResolver.event_context() of the damage event (empty = no map lookup context).
## `blow_dir` is the world direction of the blow (attacker to target): from the side or behind, the skin's
## hit_left, hit_right or hit_back clip wins when it has one. Zero = from the front.
func hit_clip(hit_info: Dictionary = {}, tier: int = FeedbackLibrary.Tier.LIGHT, blow_dir := Vector3.ZERO) -> StringName:
	var sided := _side_hit_clip(blow_dir)
	if sided != &"":
		return sided
	var own := moment_clip(&"light_hit" if tier == FeedbackLibrary.Tier.LIGHT else &"heavy_hit")
	if own == &"" and tier != FeedbackLibrary.Tier.LIGHT:
		own = moment_clip(&"light_hit")  # no heavy clip: the light one still beats the generic hit
	if own != &"":
		return own
	var ctx := hit_info.duplicate()
	ctx[&"holder_id"] = _holder_id
	_with_weapon(ctx)
	return _existing_clip(AnimationResolver.resolve(_map, &"hit", ctx))


## The skin's clip for the side the blow came from, or empty (front, no feedback.tres or no such clip).
func _side_hit_clip(blow_dir: Vector3) -> StringName:
	if _config.feedback == null or blow_dir.is_zero_approx():
		return &""
	var moment := _config.feedback.hit_side_moment(global_transform.basis.orthonormalized().inverse() * -blow_dir)
	return moment_clip(moment) if moment != &"" else &""


## The skin's clip for a battle moment when the model has it, else an empty name.
func moment_clip(moment: StringName) -> StringName:
	return _existing_clip(_skin.moment_clip(moment)) if _skin != null else &""


## Plays the moment's clip once, then the idle. False (nothing happens) when the skin has no such clip.
func play_moment(moment: StringName) -> bool:
	if _face != null:
		_face.on_moment(moment)
	var clip := moment_clip(moment)
	if clip == &"":
		return false
	_anim.get_animation(clip).loop_mode = Animation.LOOP_NONE
	_play_clip(clip, &"hit")
	return true


## Shows the skin's effect for a moment at the unit's feet, on the view itself so it outlives the body.
func play_moment_fx(look: MomentFx) -> void:
	if look == null or look.scene == null:
		return
	var holder := Node3D.new()
	add_child(holder)
	var tween := holder.create_tween()
	tween.tween_interval(maxf(look.delay, 0.001))  # tune-ok
	tween.tween_callback(func() -> void:
		var shown := look.scene.instantiate() as Node3D
		if shown is SceneFx:
			shown.size_scale = look.size
		holder.add_child(shown)
		if look.part != &"":
			shown.global_position = follow_point(look.part))
	tween.tween_interval(look.seconds)
	tween.tween_callback(holder.queue_free)


## Breaks off a one-off moment (a skipped opening) and goes to the idle.
func settle() -> void:
	_play_idle()


## The unit's turn starts: its ready moment once, then ready_loop until another clip or end_ready().
## False when the skin does not have both clips.
func begin_ready() -> bool:
	if _stagger_loop != &"":
		return false
	if _readying:
		return true
	var start := moment_clip(&"ready")
	var loop := moment_clip(&"ready_loop")
	if start == &"" or loop == &"":
		return false
	if _face != null:
		_face.on_moment(&"ready")
	_anim.get_animation(start).loop_mode = Animation.LOOP_NONE
	_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	_play_clip(start, &"attack", loop)
	_readying = true
	_pose_loop = &""
	_release_look()
	return true


## The player picked `move_id`: in the ready pose, goes through the link clip to that attack's own waiting loop
## (SkinData.ready_poses), or back to the ready_loop one. No-op outside the ready pose or when the pose stays.
func ready_for(move_id: StringName) -> void:
	if not _readying or _skin == null:
		return
	var pose := _skin.ready_pose(move_id).map(func(clip) -> StringName: return _existing_clip(StringName(clip)))
	if pose.has(&""):
		pose = []  # the model lacks one of them: this attack waits in ready_loop
	var loop: StringName = pose[0] if not pose.is_empty() else &""
	if loop == _pose_loop:
		return
	var link: StringName = pose[1] if not pose.is_empty() else _pose_back
	var next := loop if loop != &"" else moment_clip(&"ready_loop")
	_anim.get_animation(link).loop_mode = Animation.LOOP_NONE
	_anim.get_animation(next).loop_mode = Animation.LOOP_LINEAR
	_pose_back = pose[2] if not pose.is_empty() else &""  # tune-ok
	_play_clip(link, &"attack", next)
	_readying = true
	_pose_loop = loop


## The turn passed without a move (skipped, swapped out): from the ready pose back to idle.
## No-op when the unit is not in it.
func end_ready() -> void:
	if _readying:
		_play_idle()


## The loop that other clips come back to: down (a stagger, then a knockdown cue), else charging, else none (the idle).
func _held_loop() -> StringName:
	if _stagger_loop != &"":
		return _stagger_loop
	return _cue_down if _cue_down != &"" else _charge_loop


## A boss's wind-up: charge_start once, then charge_loop held until end_charge() or an attack.
## Calling it again while held does nothing. False when the skin has no charge_loop.
func begin_charge() -> bool:
	var loop := moment_clip(&"charge_loop")
	if loop == &"":
		return false
	if _charge_loop == loop:
		return true
	_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	_charge_loop = loop
	_charge_start = moment_clip(&"charge_start")
	_release_look()
	if _charge_start != &"":
		_anim.get_animation(_charge_start).loop_mode = Animation.LOOP_NONE
		_play_clip(_charge_start, &"attack", loop)
	else:
		_play_clip(loop, &"attack")
	return true


## The wind-up is over without a strike (broken, missed): back to the idle.
func end_charge() -> void:
	if _charge_loop == &"":
		return
	var playing := StringName(_anim.current_animation)
	var holding := playing == _charge_loop or playing == _charge_start
	_charge_loop = &""
	if holding:
		_play_idle()


## A stagger begins: stagger_start once, then stagger_loop until end_stagger(). False when the skin has neither clip.
func begin_stagger() -> bool:
	var start := moment_clip(&"stagger_start")
	var loop := moment_clip(&"stagger_loop")
	if loop != &"":
		_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	_stagger_loop = loop
	_drop_reaction()  # the real thing takes over from a knockdown cue
	_release_look()
	if start == &"":
		if loop == &"":
			return false
		_play_clip(loop, &"hit")
		_anim.clear_queue()
		return true
	_anim.get_animation(start).loop_mode = Animation.LOOP_NONE
	_play_clip(start, &"hit", loop)
	return true


## The stagger ends: stagger_recover once, then the idle. Without a recover clip the idle comes back at once
## (only when begin_stagger() put the unit in a stagger loop; a unit with no stagger clips is left alone).
func end_stagger() -> void:
	_stagger_loop = &""
	if play_moment(&"stagger_recover"):
		return
	if moment_clip(&"stagger_loop") != &"" or moment_clip(&"stagger_start") != &"":
		_play_idle()


## `hit_info` is AnimationResolver.event_context() of the damage event (empty = no map lookup context).
## `tier` is the hit's FeedbackLibrary.Tier (picks the skin's light or heavy hit moment); `blow_dir` as in hit_clip().
func play_hit(hit_info: Dictionary = {}, tier: int = FeedbackLibrary.Tier.LIGHT, blow_dir := Vector3.ZERO) -> void:
	if _companion != null:
		_companion.hurt()
	if _motion != null:
		_motion.hit()
	if _face != null:
		_face.on_moment(&"hit_heavy" if tier >= FeedbackLibrary.Tier.HEAVY else &"hit")
	if hit_info.get(&"move_kind", &"") == &"ultimate":
		_release_look()
	elif not blow_dir.is_zero_approx():
		look_toward(chest_position() - blow_dir)  # back along the blow: who is hitting
	if _stagger_loop != &"" and _anim.current_animation == String(moment_clip(&"stagger_start")):
		return  # still going down: the collapse plays out (the body still shakes and flashes)
	if _reaction_holds():
		return  # a react cue chose how the body takes this blow (it still shakes and flashes)
	if _stagger_loop != &"":
		tier = FeedbackLibrary.Tier.LIGHT  # a downed unit only flinches
	elif _charge_loop != &"":
		return  # the wind-up stays held (the body still shakes and flashes)
	var mapped := hit_clip(hit_info, tier, blow_dir)
	if mapped != &"":
		_play_clip(mapped, &"hit")
		return
	_play_once(&"hit")


func _process(delta: float) -> void:
	if auto_tick:
		tick(delta)


## Where the head bone is now (world), or `fallback` when there is none.
func head_position(fallback: Vector3) -> Vector3:
	var bone := _head_bone if _head_bone >= 0 or _head_look == null else _head_look.bone  # a skin without a toon preset
	if _skeleton == null or bone < 0 or not _skeleton.is_inside_tree():
		return fallback + _path_offset
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin


## Where a camera key that follows this body looks (CameraKey.FOLLOW_PARTS): "body" = its feet, wherever a path has
## taken it, or one of its bones. A model without that bone gives the feet.
func follow_point(part: StringName) -> Vector3:
	var feet := global_position + _path_offset
	var bones: Array[StringName] = []
	if _config != null and _config.prop_cues != null:
		match part:
			&"R_hand":
				bones = _config.prop_cues.right_hand_bones
			&"L_hand":
				bones = _config.prop_cues.left_hand_bones
			&"hips":
				bones = _config.prop_cues.hip_bones
	if _skeleton == null or not _skeleton.is_inside_tree():
		return feet
	for bone in bones:
		var index := _skeleton.find_bone(bone)
		if index >= 0:
			return _skeleton.global_transform * _skeleton.get_bone_global_pose(index).origin
	return feet


## The way the face looks (world): the head bone's forward, else the model's.
func head_forward() -> Vector3:
	var preset := _skin.toon_preset if _skin != null else null
	if preset != null and _skeleton != null and _head_bone >= 0:
		var turn := _head_look.world_turn() if _head_look != null else Basis.IDENTITY
		return turn * ToonLook.head_vectors(_skeleton, _head_bone, preset.head_forward_axis, preset.head_right_axis)[0]
	var basis := _model.global_transform.basis if _model != null else global_transform.basis
	return basis.orthonormalized().z


## Remembers the face meshes and the head bone, and writes the head direction once (B16).
func _setup_face_shadow() -> void:
	_face_meshes.clear()
	_head_bone = -1
	if _skin == null or _skin.toon_preset == null:
		return
	var preset := _skin.toon_preset
	for mesh in _toon_meshes:
		var surface := preset.surface_for(String(mesh.name))
		if surface != null and surface.kind == ToonSurface.Kind.FACE:
			_face_meshes.append(mesh)
	if _skeleton != null and not preset.head_bone.is_empty():
		_head_bone = _skeleton.find_bone(preset.head_bone)
	_update_face_shadow()


## Gives the face meshes the head's world forward and right. Without a head bone the model's own
## forward and right are used. Cheap, so it runs every tick, also while the body is held in hit-stop.
func _update_face_shadow() -> void:
	if _face_meshes.is_empty():
		return
	var preset := _skin.toon_preset
	var forward: Vector3
	var right: Vector3
	if _skeleton != null and _head_bone >= 0:
		var v := ToonLook.head_vectors(_skeleton, _head_bone, preset.head_forward_axis, preset.head_right_axis)
		var turn := _head_look.world_turn() if _head_look != null else Basis.IDENTITY  # the pose read here is without it
		forward = turn * v[0]
		right = turn * v[1]
	else:
		var basis := _model.global_transform.basis.orthonormalized()
		forward = (basis * preset.head_forward_axis).normalized()
		right = (basis * preset.head_right_axis).normalized()
	for mesh in _face_meshes:
		mesh.set_instance_shader_parameter("head_forward", forward)
		mesh.set_instance_shader_parameter("head_right", right)


## One frame of this fighter's clock (B09, one clock for clip and cloth). `dt` is game time: the
## battle clock's slow motion already shrank it, and a paused tree does not call it. While a
## hit-stop holds the body, or the time factor is 0, neither the clip nor the skeleton advances
## at all (any advance, even by 0 s, would move the cloth springs). Otherwise both advance by
## `dt * time factor`, the clip first so the springs follow the new pose.
func tick(dt: float) -> void:
	if dt <= 0.0 or _stopped:
		return
	if _frozen:
		var keeps := _freeze_pace
		_freeze_left -= dt
		_tick_shake(dt)
		if _freeze_left <= FREEZE_DONE_SECONDS:
			_end_freeze()
		if keeps <= 0.0:
			_update_face_shadow()
			return  # the frame the count runs out is still held
		dt *= keeps
	_advance_path(dt)
	var step := dt * _time_factor
	if _companion != null and step > 0.0:
		_companion.tick(step)
	if step <= 0.0 or _anim == null:
		_update_face_shadow()
		return
	if _queued_switch:
		_queued_switch = false
		_switch_started(true)  # the queued clip's first pose arrives in this advance (see below)
	var clip_before := _anim.current_animation
	_end_looping_attack(step)
	if not _warp_keys.is_empty() and _anim.current_animation == _warp_clip:
		_advance_warped(step)
	else:
		_anim.advance(step)
	_tick_idle_variation(step)
	if _face != null:
		_face.set_swinging(_swing_clip != "" and _anim.current_animation == _swing_clip)
		_face.tick(step)  # right after the body clip, before the skeleton's own advance
	_end_clip_early()
	if _anim.current_animation != clip_before:
		# A queued clip (the idle, a recover clip, a loop) took over inside advance(). Godot names it at
		# once but still shows the old clip's last pose this frame; its own pose comes with the
		# next advance. Fade from both frames: the second one holds the real gap.
		_switch_started(true)
		_queued_switch = true
	_advance_wind(step)
	if _head_look != null:
		_head_look.living = _face != null and _face.is_held() and not _defeated
	if _breath != null:
		_tell_breath()
	if _skeleton != null:
		_skeleton.advance(step)
	if _trail != null:
		_trail.tick(step)  # after the pose, on this fighter's clock: a hit-stop returned above
	if _traced != null:
		_traced.tick(step)
		_make_room_for_traced()
	if _changed != null:
		_changed.tick(step)
	_update_face_shadow()


## The wind on the cloth for this fighter's own clock: steady, or swinging as a sine when the
## skin's wind_sway_hz is above 0. Only called with a real step, so a hit-stop holds it too.
func _advance_wind(step: float) -> void:
	if _cloth_sim == null or _skin == null or _skin.skirt_physics == null:
		return
	var data := _skin.skirt_physics
	if data.wind_sway_hz <= 0.0 and _gusts.is_empty():
		return
	var wind := data.wind
	if data.wind_sway_hz > 0.0:
		_cloth_time += step
		wind *= sin(TAU * data.wind_sway_hz * _cloth_time)
	var to_cloth := (_cloth_sim.get_parent() as Node3D).global_basis.orthonormalized().inverse()  # the springs read a push in the skeleton's space
	for gust_now in _gusts:
		gust_now["t"] += step / gust_now["seconds"]
		wind += to_cloth * gust_now["force"] * gust_share(gust_now["t"], gust_now["rise"])
	_gusts = _gusts.filter(func(g: Dictionary) -> bool: return g["t"] < 1.0)
	_cloth_sim.external_force = wind


## A gust cue: `force` (world direction and strength) pushes the cloth and hair for `seconds`, on this fighter's own
## clock. It swells over the share `rise` of its time and then calms down; the springs do the swinging after it.
func gust(force: Vector3, seconds: float, rise: float) -> void:
	if _cloth_sim != null and seconds > 0.0:
		_gusts.append({"force": force, "seconds": seconds, "rise": rise, "t": 0.0})


## The blow pushes the loose parts along `force` (world) for a moment. One kick at a time, so a flurry never adds up.
func _kick_cloth(force: Vector3, lib: FeedbackLibrary) -> void:
	_gusts = _gusts.filter(func(g: Dictionary) -> bool: return not g.has("kick"))
	gust(force + Vector3.UP * force.length() * lib.cloth_kick_lift, lib.cloth_kick_seconds(), lib.cloth_kick_rise_share)
	if not _gusts.is_empty():
		_gusts[-1]["kick"] = true


## How strong a gust blows at the share `t` of its time.
static func gust_share(t: float, rise: float) -> float:
	if t >= 1.0:
		return 0.0
	return smoothstep(0.0, rise, t) if t < rise else 1.0 - smoothstep(rise, 1.0, t)


func _end_gusts() -> void:
	if _gusts.is_empty():
		return
	_gusts.clear()
	if _cloth_sim != null and _skin.skirt_physics.wind_sway_hz <= 0.0:
		_cloth_sim.external_force = _skin.skirt_physics.wind


## This fighter's own time factor: 1 normal, 0.2 slowed (a later slow cue), 0 stopped. It slows
## the clip, the cloth and the movement tweens together. A hit-stop holds the body on top of it.
func set_time_factor(factor: float) -> void:
	_time_factor = maxf(factor, 0.0)
	_apply_clock_to_tweens()


## The factor the body moves at right now: 0 while a hit-stop holds it, else the set factor.
func time_factor() -> float:
	if _stopped:
		return 0.0
	return _time_factor * _freeze_pace if _frozen else _time_factor


## Stops this fighter completely, with everything that hangs on it (auras, tweens, sounds), or lets it go on where it
## stood. Its own time factor and a running hit-stop are kept and count again afterwards. See WorldStop.
func set_stopped(on: bool) -> void:
	if on == _stopped:
		return
	_stopped = on
	process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	_apply_clock_to_tweens()


func is_stopped() -> bool:
	return _stopped


## Hit-stop: holds the body (the clip, the cloth and the movement tweens) for `seconds` of game
## time, counted by tick(), so slow motion stretches it. Effects, numbers and the camera are not
## touched. A new freeze while one runs restarts the count. Clip marks wait with the frozen clip.
## `keeps` above 0: the body goes on at that share of its pace instead of standing still.
func freeze_body(seconds: float, keeps := 0.0) -> void:
	if seconds <= 0.0 or not is_inside_tree():
		return
	_freeze_left = seconds
	if not _frozen or keeps != _freeze_pace:
		_frozen = true
		_freeze_pace = keeps
		_apply_clock_to_tweens()


func _end_freeze() -> void:
	_frozen = false
	_freeze_left = 0.0
	_shake_peak = 0.0
	_shake_offset = Vector3.ZERO
	_apply_reaction()
	_apply_clock_to_tweens()


## Hit reaction of the target (B12), called by the battle next to freeze_body(): while the hit-stop
## holds the body it jitters along the blow (peak and decay to 0 by the end of the freeze, driven by
## tick() so slow motion stretches it); an imported model also squashes and is knocked back, as clock
## tweens that wait during the freeze. The push shoots off, slides to a stop and springs home; the body leans away
## with it. The numbers come from `lib` (feedback.tres) by `tier`, and `strength` is the share of them this blow has.
## Nobody waits for any of it.
## `blow_dir` is the world direction of the blow (attacker to target). `kills` leaves the body where it was pushed (the
## defeat animation plays there and the body is hidden), no slide back; a timeline's own tier says nothing about that.
## `has_ring`: the move draws its own ring on the floor, so the slide raises only its dust.
func react(lib: FeedbackLibrary, tier: int, blow_dir: Vector3, freeze_seconds: float, strength := 1.0, kills := false, has_ring := false) -> void:
	if lib == null or not is_inside_tree():
		return
	_end_brace()
	var flat := Vector3(blow_dir.x, 0.0, blow_dir.z)
	if flat.length_squared() < 0.000001:  # tune-ok
		flat = global_transform.basis.x
	var local := global_transform.basis.inverse() * flat.normalized()
	_shake_dir = local.normalized() if local.length_squared() > 0.000001 else Vector3.RIGHT  # tune-ok
	var metres_per_unit := 1.0 / maxf(global_transform.basis.get_scale().x, 0.0001)  # tune-ok
	if _frozen and freeze_seconds > 0.0:
		_shake_peak = lib.victim_shake(tier) * metres_per_unit
		_shake_total = freeze_seconds
		_shake_time = 0.0
		_shake_frequency = lib.victim_shake_frequency
	if _model == null:
		return
	for t in _react_tweens:
		if t.is_valid():
			t.kill()
	_react_tweens.clear()
	_squash = lib.squash_amount(tier)
	var squash_tween := _track_move(create_tween())
	squash_tween.tween_method(_set_squash, _squash, 0.0, lib.squash_recover_seconds())
	_react_tweens.append(squash_tween)
	# How far it goes is worked out on the first step, after the hit-stop: a timeline may start the blow first and send
	# the body off on its path later in the same frame. A list each, so every function below reads the same value.
	var along := _shake_dir
	var push_from := _knock
	var tilt_from := _tilt
	var push := [Vector3.ZERO]
	var tilt := [Vector3.ZERO]
	var aimed := [false]
	var aim := func() -> void:
		if aimed[0]:
			return
		aimed[0] = true
		var share := strength * (lib.on_path_share if _path != null else 1.0)
		# A weaker blow never pulls back a body that an earlier one sent further.
		push[0] = along * maxf(lib.knockback_metres(tier) * share * metres_per_unit, push_from.dot(along))
		tilt[0] = Vector3.UP.cross(along).normalized() * deg_to_rad(lib.lean_degrees(tier)) * share
	var puffs := [0]  # a list, so the slide's function can count in it
	var raises_dust := strength >= 1.0
	var slide := func(t: float) -> void:
		aim.call()
		_set_knock(push_from.lerp(push[0], FeedbackLibrary.slide_share(t, lib.push_drag)))
		if raises_dust and push_from.distance_to(_knock) >= puffs[0] * lib.dust_every_metres * metres_per_unit:
			_raise_dust(lib, tier, puffs[0] == 0 and not has_ring)
			puffs[0] += 1
	var spring := func(t: float) -> void:
		_set_knock(push[0] * FeedbackLibrary.spring_back(t, lib.push_overshoot, lib.spring_swings))
	var knock_tween := _track_move(create_tween())
	knock_tween.tween_method(slide, 0.0, 1.0, lib.knockback_seconds(tier))
	if not kills:
		knock_tween.tween_interval(lib.push_hold_seconds())
		knock_tween.tween_method(spring, 0.0, 1.0, lib.knockback_return_seconds())
	_react_tweens.append(knock_tween)
	var lean := func(t: float) -> void:
		aim.call()
		_set_tilt(tilt_from.lerp(tilt[0], FeedbackLibrary.slide_share(t, lib.push_drag)))
	var upright := func(t: float) -> void:
		_set_tilt(tilt[0] * FeedbackLibrary.spring_back(t, lib.lean_overshoot, lib.spring_swings))
	var lean_tween := _track_move(create_tween())
	lean_tween.tween_method(lean, 0.0, 1.0, lib.lean_seconds())
	lean_tween.tween_method(upright, 0.0, 1.0, lib.lean_return_seconds())
	_react_tweens.append(lean_tween)
	_kick_cloth(flat.normalized() * lib.cloth_kick(tier) * strength, lib)
	_apply_reaction()


## The attacker's side of a close blow: once its hit-stop lets go the body goes on along `blow_dir` and settles back
## to exactly where it was. Only the picture moves, on this fighter's own clock, and nobody waits for it.
func follow_through(lib: FeedbackLibrary, tier: int, blow_dir: Vector3, strength := 1.0) -> void:
	var flat := Vector3(blow_dir.x, 0.0, blow_dir.z)
	if lib == null or _model == null or not is_inside_tree() or flat.is_zero_approx():
		return
	if _follow_tween != null:
		_follow_tween.kill()
	var from := _follow
	var to := global_transform.basis.inverse() * flat.normalized() * lib.follow_through(tier) * strength
	var go := func(t: float) -> void:
		_set_follow(from.lerp(to, FeedbackLibrary.slide_share(t, lib.push_drag)))
	var settle := func(t: float) -> void:
		_set_follow(to * FeedbackLibrary.spring_back(t, lib.push_overshoot, lib.spring_swings))
	_follow_tween = _track_move(create_tween())
	_follow_tween.tween_method(go, 0.0, 1.0, lib.follow_through_seconds())
	_follow_tween.tween_method(settle, 0.0, 1.0, lib.follow_through_return_seconds())


func _set_follow(value: Vector3) -> void:
	_follow = value
	_apply_reaction()


## Smooth deterministic jitter (two sines that never line up) along the blow, shrinking to 0.
func _tick_shake(dt: float) -> void:
	if _shake_peak <= 0.0 or _shake_total <= 0.0:
		return
	_shake_time += dt
	var left := clampf(_freeze_left / _shake_total, 0.0, 1.0)
	var wave := 0.65 * sin(TAU * _shake_frequency * _shake_time) + 0.35 * sin(TAU * _shake_frequency * 1.7 * _shake_time + 1.3)  # tune-ok
	_shake_offset = _shake_dir * (_shake_peak * left * wave)
	_apply_reaction()


func _set_squash(value: float) -> void:
	_squash = value
	_apply_reaction()


func _set_knock(value: Vector3) -> void:
	_knock = value
	_apply_reaction()
	_place_floor_parts()


## A puff under the sliding feet, and `with_ring` the ring of a big hit. They play by themselves.
func _raise_dust(lib: FeedbackLibrary, tier: int, with_ring: bool) -> void:
	if fx == null or _path_offset.y > lib.dust_highest:
		return
	var feet := global_position + _path_offset + global_transform.basis * _knock
	if lib.slide_dust != null and lib.dust_size(tier) > 0.0:
		fx.element_burst(lib.slide_dust.look, lib.slide_dust.look.palette, feet, lib.dust_size(tier))
	if with_ring and lib.slide_ring != null and lib.ring_size(tier) > 0.0:
		fx.element_burst(lib.slide_ring.look, lib.slide_ring.look.palette, feet, lib.ring_size(tier))


func _set_tilt(value: Vector3) -> void:
	_tilt = value
	_apply_reaction()


## Writes the reaction node: position = push-back + follow-through + jitter, scale = squash with the volume roughly held, turned
## around the feet while the body braces or leans away from a blow.
func _apply_reaction() -> void:
	if _reaction == null:
		return
	var squash := _squash + _brace * _config.body_cues.brace_sink if _brace > 0.0 else _squash
	var form := Basis.from_scale(Vector3(1.0 + squash * 0.5, 1.0 - squash, 1.0 + squash * 0.5))  # tune-ok
	if _brace > 0.0:
		form = Basis(_brace_axis, _brace * deg_to_rad(_config.body_cues.brace_lean_degrees)) * form
	if not _tilt.is_zero_approx():
		form = Basis(_tilt.normalized(), _tilt.length()) * form
	var tumble := Transform3D.IDENTITY
	if _path_spin != 0.0:
		var middle := Vector3.UP * _config.body_cues.spin_height
		var over := Basis(global_transform.basis.inverse() * _path_right(), -_path_spin * TAU)
		tumble = Transform3D(over, middle - over * middle)
	if _path_turn != 0.0:
		form *= Basis(Vector3.UP, _path_turn)
	_reaction.transform = Transform3D(Basis.IDENTITY, _knock + _follow + _shake_offset + path_offset_local()) * tumble * Transform3D(form, Vector3.ZERO)


## Drops any reaction at once (a teleport or a new battle position).
func _reset_reaction() -> void:
	for t in _react_tweens:
		if t.is_valid():
			t.kill()
	_react_tweens.clear()
	if _brace_tween != null:
		_brace_tween.kill()
	if _follow_tween != null:
		_follow_tween.kill()
	_follow = Vector3.ZERO
	_brace = 0.0
	_knock = Vector3.ZERO
	_tilt = Vector3.ZERO
	_squash = 0.0
	_shake_peak = 0.0
	_shake_offset = Vector3.ZERO
	_apply_reaction()
	_place_floor_parts()


# --- Timeline cues on the body: path, hide and show, react ---------------------

## Sends the body along `path` (frames at `fps`), away from and back to its own place. `toward` is the world
## direction to the other fighter. Only the picture moves: `position`, and so every way home, stays as it is.
## It starts from where the body is now, so a second path takes over in the air without a jump. A hit-stop
## holds it; an ultimate's slow motion on its targets does not, so its frames stay the timeline's frames.
## Returns the number to ask is_on_path() with.
func follow_path(path: BodyPath, toward: Vector3, fps: int) -> int:
	var flat := Vector3(toward.x, 0.0, toward.z)
	_path_toward = flat.normalized() if not flat.is_zero_approx() else _facing()
	_path = path
	_path_id += 1
	_path_time = 0.0
	_path_fps = maxi(fps, 1)
	_path_from = Vector3(_path_offset.dot(_path_right()), _path_offset.y, _path_offset.dot(_path_toward))
	_path_turn_from = _path_turn
	_path_turn_to = _facing().signed_angle_to(_path_toward, Vector3.UP) if path.faces_other else 0.0
	_show_path(0.0)
	if not _path.at(0.0, _path_from).is_equal_approx(_path_from):
		_forget_motion()  # its first point is at frame 0: a jump
	return _path_id


## True while the body is on the path follow_path() gave that number to.
func is_on_path(id: int) -> bool:
	return _path != null and _path_id == id


func is_on_any_path() -> bool:
	return _path != null


## True from the start of its fall on.
func is_defeated() -> bool:
	return _defeated


## World metres the body is away from its place (a path cue), zero when it stands there.
func path_offset() -> Vector3:
	return _path_offset


func _facing() -> Vector3:
	var ahead := -global_transform.basis.z
	return Vector3(ahead.x, 0.0, ahead.z).normalized()


func _path_right() -> Vector3:
	return _path_toward.cross(Vector3.UP)


func _advance_path(dt: float) -> void:
	if _path == null or _time_factor <= 0.0:
		return
	var before := _path_time * _path_fps
	_path_time += dt
	var now := _path_time * _path_fps
	var jumped := _path.jumps_between(before, now)
	_show_path(now)
	if now >= _path.last_frame():
		_path = null
	if jumped:
		_forget_motion()


func _show_path(frame: float) -> void:
	var spot := _path.at(frame, _path_from)
	_path_spin = 0.0 if frame >= _path.last_frame() else _path.spin_at(frame)
	_path_turn = _turn_at(frame)
	_set_path_offset(_path_right() * spot.x + Vector3.UP * spot.y + _path_toward * spot.z)


## How far the body is turned at `frame` of its path: soon to the other fighter, and straight again when it is home.
func _turn_at(frame: float) -> float:
	var last := float(_path.last_frame())
	if frame >= last or (_path_turn_from == 0.0 and _path_turn_to == 0.0):
		return 0.0
	var turn_frames := float(_config.body_cues.path_turn_frames)
	var there := lerpf(_path_turn_from, _path_turn_to, smoothstep(0.0, turn_frames, frame))
	return there * (1.0 - smoothstep(last - turn_frames, last, frame))


## The body jumped: no ribbon from the old spot and no cloth flying after it.
func _forget_motion() -> void:
	if _trail != null:
		_trail.clear()
	_reset_cloth()


func _set_path_offset(offset: Vector3) -> void:
	_path_offset = offset
	_apply_reaction()
	_place_floor_parts()
	var shadow := _blob_shadow()
	var limits: BodyCueConfig = _config.body_cues
	if shadow != null and limits != null:
		shadow.scale = Vector3.ONE * lerpf(1.0, limits.shadow_smallest, clampf(offset.y / limits.shadow_shrink_height, 0.0, 1.0))


## Puts what lies on the floor under the body: where its path has it, and where a blow pushed it from there.
func _place_floor_parts() -> void:
	var local := path_offset_local() + _knock
	for part: Node3D in [_ring, _blob_shadow(), _floor_mark]:  # they go along, but stay on the floor
		if part != null:
			part.position = Vector3(local.x, part.position.y, local.z)
	for child in get_children():  # a shield's thin mark (EffectsPlayer) stays round the body
		if child.has_meta(&"mark"):
			(child as Node3D).position = Vector3(local.x, (child as Node3D).position.y, local.z)


## The skin's second model at this fighter's side, or null.
func companion() -> CompanionView:
	return _companion


## The path's offset in this view's own space.
func path_offset_local() -> Vector3:
	return global_transform.basis.inverse() * _path_offset if not _path_offset.is_zero_approx() else Vector3.ZERO


## Hides the body with its weapon, shadow, ring and everything else on it, or shows it again. Not the same
## switch as `visible`, which belongs to the stage (only the acting hero is on it).
func set_cue_hidden(on: bool) -> void:
	if on == _cue_hidden:
		return
	_cue_hidden = on
	if on:
		for child in get_children():
			if child is Node3D and child != _pick_area and (child as Node3D).visible:
				_hidden_parts.append(child)
				(child as Node3D).hide()
	else:
		for part in _hidden_parts:
			if is_instance_valid(part):
				part.show()
		_hidden_parts.clear()
		_ring.visible = _ring_material.albedo_color.a > 0  # the turn may have changed meanwhile
	_forget_motion()


func is_cue_hidden() -> bool:
	return _cue_hidden


## A face cue: this expression stays until the next one, release_face(), a hit on this body or its defeat.
## False when its face has none for the word; a body without a moving face just keeps the one it has.
func hold_face(word: StringName, cut := false, strength := 1.0, look: StringName = &"") -> bool:
	_end_idle_variation()  # a move's face wins; the variation's would let it go again
	return _face == null or _face.hold(word, cut, strength, look)


## Blows are coming in so many seconds: the face holds its blinks around them.
func expect_face_contacts(seconds_until: PackedFloat32Array) -> void:
	if _face != null:
		_face.expect_contacts(seconds_until)


func release_face() -> void:
	if _face != null:
		_face.release()


## A react cue: the body takes the blow the way `reaction` says (BodyCueConfig.REACTIONS). A launch or a
## knockdown is held, drifting on slowly, until get_up. In the air light and heavy kick the launch clip again.
## A body in a real stagger only flinches, and a boss keeps its wind-up. Returns the skin moment that played:
## not the first of its list = a stand-in, empty = the plain hit clip or nothing.
## `from` is the world direction the blow comes from (zero = the front), for `brace`.
func play_reaction(reaction: StringName, from := Vector3.ZERO) -> StringName:
	var data := _config.body_cues
	if reaction == &"brace":
		return _start_brace(from)
	var getting_up := reaction == &"get_up"
	if _anim == null or data == null:
		if not getting_up:
			play_hit()
		return &""
	if _defeated:
		return _wanted_moment(reaction)
	if _stagger_loop != &"" or _charge_loop != &"":
		if not getting_up:
			play_hit()
		return _wanted_moment(reaction)
	if _cue_held == &"launch" and reaction in [&"light", &"heavy"]:
		reaction = &"launch"
	var moment := _first_moment(data.reaction_moments.get(reaction, PackedStringArray()))
	var loop := moment_clip(_first_moment(data.reaction_loops.get(reaction, PackedStringArray())))
	var holds := reaction in [&"launch", &"knockdown"]
	if holds or getting_up:
		_drop_reaction()
	if moment == &"":
		_cue_clip = ""
		if getting_up:
			_play_idle()
		else:
			play_hit()
		return &""
	var clip := moment_clip(moment)
	_anim.get_animation(clip).loop_mode = Animation.LOOP_NONE
	if holds:
		_cue_held = reaction
		_release_look()
	if loop != &"":
		_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
		_cue_down = loop
	_play_clip(clip, &"hit")
	_cue_clip = String(clip)
	if holds and loop == &"":
		var length := _anim.get_animation(clip).length
		var kept := length * data.hold_share
		warp_clip(clip, PackedVector2Array([Vector2.ZERO, Vector2(kept, kept), Vector2(kept + (length - kept) / data.hold_rate, length)]))
	return moment


## Just before a blow: the skin's own clip for it, or without one the body leans away and sinks into its knees. The
## blow (react) lets go of the lean, so it flows into the hit; when none comes it straightens up by itself. A body
## that is down, staggered or winding up does not brace.
func _start_brace(from: Vector3) -> StringName:
	var data := _config.body_cues
	if data == null or _defeated or _stagger_loop != &"" or _charge_loop != &"" or _cue_held != &"" or not is_inside_tree():
		return &"brace"
	var clip := moment_clip(&"brace")
	if clip != &"" and _anim != null:
		_anim.get_animation(clip).loop_mode = Animation.LOOP_NONE
		_play_clip(clip, &"hit")
		return &"brace"
	var toward := Vector3(from.x, 0.0, from.z)
	if toward.is_zero_approx():
		toward = _facing()
	_brace_axis = (global_transform.basis.inverse() * Vector3.UP.cross(-toward.normalized())).normalized()
	_tween_brace(1.0, data.brace_in_seconds)
	_brace_tween.tween_interval(data.brace_hold_seconds)
	_brace_tween.tween_method(_set_brace, 1.0, 0.0, data.brace_out_seconds)
	return &"brace"


func _end_brace() -> void:
	if _brace > 0.0 or (_brace_tween != null and _brace_tween.is_valid()):
		_tween_brace(0.0, _config.body_cues.brace_out_seconds)


func _tween_brace(to: float, seconds: float) -> void:
	if _brace_tween != null:
		_brace_tween.kill()
	_brace_tween = _track_move(create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	_brace_tween.tween_method(_set_brace, _brace, to, seconds)


func _set_brace(value: float) -> void:
	_brace = value
	_apply_reaction()


## True while a launch or knockdown from a react cue is held.
func is_reaction_held() -> bool:
	return _cue_held != &""


func _wanted_moment(reaction: StringName) -> StringName:
	return StringName(_config.body_cues.reaction_moments[reaction][0])


## The first of `moments` this skin has a clip for, or empty.
func _first_moment(moments: PackedStringArray) -> StringName:
	for moment in moments:
		if moment_clip(StringName(moment)) != &"":
			return StringName(moment)
	return &""


## True while a blow's own hit clip may not replace the clip of a react cue.
func _reaction_holds() -> bool:
	if _cue_held != &"":
		return true
	return not _cue_clip.is_empty() and _anim != null and _anim.current_animation == _cue_clip \
			and _anim.current_animation_position < _config.body_cues.react_keep_seconds


func _drop_reaction() -> void:
	_cue_held = &""
	_cue_down = &""


## The move is over or broken off: the body is at its place, visible, and out of a held reaction. Does nothing
## to a body no cue touched.
func end_body_cues() -> void:
	release_face()
	if _companion != null:
		_companion.stop()
	if _head_look != null and _head_look.is_following():
		_head_look.release()
	if _worn_look != null:
		_worn_look.leave(_config.body_cues.worn_leave_seconds)
	if _steer != null:
		_steer.leave()
	if _traced != null:
		_traced.leave()
	_end_gusts()
	_end_brace()
	_path = null
	var moved := _path_offset != Vector3.ZERO or _path_spin != 0.0 or _path_turn != 0.0
	_path_spin = 0.0
	_path_turn = 0.0
	if moved:
		_set_path_offset(Vector3.ZERO)
		_forget_motion()
	set_cue_hidden(false)
	_cue_clip = ""
	if _cue_held != &"":
		_drop_reaction()
		if _anim != null and not _defeated:
			_play_idle()


## Remembers a movement tween so a hit-stop can hold it; a tween made during a freeze starts held.
func _track_move(tween: Tween) -> Tween:
	_move_tweens = _move_tweens.filter(func(t: Tween) -> bool: return t.is_valid())
	_move_tweens.append(tween)
	_clock_tween(tween)
	return tween


## Movement tweens follow the fighter's clock: held at 0, else played at the factor.
func _apply_clock_to_tweens() -> void:
	for t in _move_tweens:
		if t.is_valid():
			_clock_tween(t)


func _clock_tween(t: Tween) -> void:
	var f := time_factor()
	if f <= 0.0:
		if t.is_running():
			t.pause()
			t.set_meta(HELD_TWEEN, true)
	else:
		t.set_speed_scale(f)
		# Only what the clock paused: play() on a tween that finished or was killed is an error.
		if t.has_meta(HELD_TWEEN):
			t.remove_meta(HELD_TWEEN)
			t.play()


## Where shots leave from: the weapon's Muzzle, else a spot in front of the chest.
func muzzle_position() -> Vector3:
	var hidden := _skin != null and not _skin.weapon_shown_in.is_empty() and _muzzle != null and not _muzzle.is_visible_in_tree()
	if _muzzle != null and is_instance_valid(_muzzle) and not hidden:
		return _muzzle.global_position
	return to_global(_config.fallback_muzzle * scale.y * _anchor_mult) + _path_offset


## The middle of the body, where hits land and shots aim.
func chest_position() -> Vector3:
	return global_position + _path_offset + Vector3.UP * _config.chest_height * scale.y * _anchor_mult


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
	end_body_cues()
	_reset_reaction()
	if _head_look != null:
		_head_look.reset()
	if _worn_look != null:
		_worn_look.reset()
	if _steer != null:
		_steer.reset()
	if _traced != null:
		_traced.reset()
		_make_room_for_traced()
	if _trail != null:
		_trail.clear()  # a teleport: no ribbon from the old spot
		_trail.set_emitting(false)
	look_at(Vector3(look_target.x, at.y, look_target.z), Vector3.UP)
	_reset_cloth()


## Sets the size of the whole view (back-row heroes are a little smaller).
func set_size_factor(factor: float) -> void:
	scale = Vector3.ONE * factor


## Moves to a new battle position (a swap or a replacement): the new place
## becomes home. Position and size tween together.
func relocate(at: Vector3, factor: float, duration: float) -> Tween:
	home_position = at
	end_body_cues()
	var tween := _track_move(create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT))
	tween.tween_property(self, "position", at, duration)
	tween.tween_property(self, "scale", Vector3.ONE * factor, duration)
	return tween


## Colors the ring under the unit. Color.TRANSPARENT hides it.
func set_ring(color: Color) -> void:
	_ring.visible = color.a > 0 and not _cue_hidden
	_ring_material.albedo_color = color


## World position where the name and HP bar are drawn.
func status_anchor() -> Vector3:
	return global_position + _path_offset + Vector3.UP * _config.status_height * scale.y * _anchor_mult


## World position where damage numbers appear.
func number_anchor() -> Vector3:
	return global_position + _path_offset + Vector3.UP * _config.number_height * scale.y * _anchor_mult


## Slides to `target`. Going out from home it first pulls back a little (anticipation) and
## arrives with a slight overshoot; going home it eases in and out. Numbers: MotionSmoothing.
## `ease_name` (a travel cue's name: in, in_out, linear; empty or out = the default) changes the curve.
func move_to(target: Vector3, duration: float, ease_name: StringName = &"") -> Tween:
	var tween := _track_move(create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT))
	match ease_name:
		&"in":
			tween.set_ease(Tween.EASE_IN)
		&"in_out":
			tween.set_ease(Tween.EASE_IN_OUT)
		&"linear":
			tween.set_trans(Tween.TRANS_LINEAR)
	var going_home := target.is_equal_approx(home_position)
	if _smooth != null:
		if going_home:
			if _smooth.return_ease_in_out:
				tween.set_ease(Tween.EASE_IN_OUT)
		else:
			var out := target - position
			if _smooth.anticipation_distance > 0.0 and _smooth.anticipation_time > 0.0 and out.length() > 0.0:
				tween.tween_property(self, "position", position - out * _smooth.anticipation_distance, _smooth.anticipation_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if _smooth.arrive_overshoot:
				tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "position", target, duration)
	return tween


## The target's hit flash. `tier` (FeedbackLibrary.Tier) picks how white it goes and how many frames
## it holds and fades (feedback.tres); no tier = light. The flash tween is not a movement tween, so a
## hit-stop does not freeze it: its hold plays out during the freeze.
func flash(hit_info: Dictionary = {}, tier: int = FeedbackLibrary.Tier.LIGHT, share := 1.0, blow_dir := Vector3.ZERO) -> Tween:
	var tween := create_tween()
	var lib: FeedbackLibrary = _config.feedback
	# Fallback values, used only when no feedback.tres is loaded.
	var alpha := 0.6  # tune-ok
	var hold := _config.hit_flash_duration * 0.25  # tune-ok
	var fade := _config.hit_flash_duration  # tune-ok
	var bright := 1.0  # tune-ok
	if lib != null:
		alpha = lib.flash_alpha(tier)
		hold = lib.flash_hold_seconds(tier)
		fade = lib.flash_fade_seconds(tier)
		bright = lib.flash_brightness
	if not SaveStore.flashes_on():  # the player's switch: no white, but the same hit clip and the same length
		if _material == null:
			play_hit(hit_info, tier, blow_dir)
		tween.tween_interval(hold + fade)
		return tween
	var strength := 1.0
	if not FlashLimiter.full_body_flash(lib.flash_min_gap if lib != null else 0.0):  # white again too soon: softer
		strength = FlashLimiter.soft(lib.flash_repeat_strength if lib != null else 0.0)
		alpha *= strength
		bright = 1.0  # an HDR white would still look white at a low alpha
	if share < 1.0:  # a toned-down flash (VfxConfig.hero_hit_flash)
		strength *= share
		alpha *= share
		bright = 1.0
	var hot := Color(_config.hit_flash_color.r * bright, _config.hit_flash_color.g * bright, _config.hit_flash_color.b * bright)
	if _material == null:
		play_hit(hit_info, tier, blow_dir)
		var toon := not _toon_meshes.is_empty()
		if toon:
			# Toon meshes flash through their instance uniforms, same hold and fade; the overlay is not on them.
			var lin := hot.srgb_to_linear()
			for mesh in _toon_meshes:
				mesh.set_instance_shader_parameter("flash_color", Vector3(lin.r, lin.g, lin.b))
			_set_toon_flash(alpha)
		if _overlay != null:
			_overlay.albedo_color = Color(hot, alpha)
		tween.tween_interval(hold)
		if _overlay != null:
			tween.tween_property(_overlay, "albedo_color", _overlay_base, fade)
		if toon:
			if _overlay != null:
				tween.parallel()  # fade together with the overlay
			tween.tween_method(_set_toon_flash, alpha, 0.0, fade)
		if not toon and _overlay == null:
			tween.tween_interval(fade)
		return tween
	_material.albedo_color = _base_color.lerp(hot, strength)
	tween.tween_interval(hold)
	tween.tween_property(_material, "albedo_color", _base_color, fade)
	return tween


## The meshes that are this fighter's body: the model or capsule with whatever it holds. Not the turn ring,
## the blob shadow, status auras, the weapon trail or the lines of a traced weapon.
func body_meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		if not mesh is WeaponTrail and not mesh.mesh is QuadMesh and not mesh.has_meta(TracedWeapons.LINES_META):
			out.append(mesh)
	return out


## Sets the hit flash amount (0 none .. 1 full) on every toon mesh.
func _set_toon_flash(amount: float) -> void:
	for mesh in _toon_meshes:
		mesh.set_instance_shader_parameter("hit_flash", amount)


## The boss look for phase `index` (0 = opening): a tint over the model and a colored light, from the skin's data.
func set_phase_look(index: int) -> void:
	if _skin == null:
		return
	var tint := Color(1, 1, 1, 0)
	if not _skin.phase_tints.is_empty():
		tint = _skin.phase_tints[mini(index, _skin.phase_tints.size() - 1)]
	_overlay_base = tint
	for mesh in _toon_meshes:
		var lin := tint.srgb_to_linear()  # the shader mixes it into linear colour
		mesh.set_instance_shader_parameter("tint", Vector4(lin.r, lin.g, lin.b, tint.a))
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
	_phase_rim = _skin.phase_rims[mini(index, _skin.phase_rims.size() - 1)] if not _skin.phase_rims.is_empty() else Color.TRANSPARENT
	_set_edge_glow(_phase_rim)
	var boost := _skin.phase_emit[mini(index, _skin.phase_emit.size() - 1)] if not _skin.phase_emit.is_empty() else 1.0
	for mesh in _toon_meshes:
		mesh.set_instance_shader_parameter("glow_boost", boost)
	if _aura != null:
		_aura.set_phase(index)
	_set_floor_mark(_skin.phase_floor[mini(index, _skin.phase_floor.size() - 1)] if not _skin.phase_floor.is_empty() else Color.TRANSPARENT)


## The soft light behind a skin that must read dark against it (see SkinData.back_glow).
func _add_back_glow() -> void:
	if _skin == null or _skin.back_glow.a <= 0.0:
		return
	_body.add_child(BACK_GLOW.create(_skin.back_glow, _skin.back_glow_size, _skin.back_glow_height, _skin.back_glow_depth))


## The charge warning's edge glow: 0 = the phase's own edge, 1 = the warning color.
func set_warning_glow(amount: float) -> void:
	if _skin != null:
		_set_edge_glow(_phase_rim.lerp(_skin.telegraph_rim, amount))


## The warning color of a charge (alpha 0 = the shared red ball).
func warning_color() -> Color:
	return _skin.telegraph_rim if _skin != null else Color.TRANSPARENT


func _set_edge_glow(color: Color) -> void:
	var lin := color.srgb_to_linear()
	for mesh in _toon_meshes:
		mesh.set_instance_shader_parameter("edge_glow", Vector4(lin.r, lin.g, lin.b, color.a))


## The turning sigil on the floor under a boss in a later phase; a clear color takes it away.
func _set_floor_mark(color: Color) -> void:
	if _floor_mark != null:
		_floor_mark.queue_free()
		_floor_mark = null
	var vfx := _config.vfx
	if vfx == null or color.a <= 0.0:
		return
	_floor_mark = BossMarks.sigil(vfx.phase_floor_diameter * _anchor_mult, vfx.phase_floor_blades, color)
	_floor_mark.position = Vector3.UP * 0.05  # just above the floor  # tune-ok
	add_child(_floor_mark)
	BossMarks.spin(_floor_mark, vfx.phase_floor_spin_time)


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


## `hit_info` is AnimationResolver.event_context() of the killing hit (empty when unknown).
## The death clip (or placeholder motion) plays in full, then an enemy's body dissolves; the body is
## hidden at the end. A hero just stays down until then. The tween runs on this fighter's clock, so a
## hit-stop holds it with the clip.
func play_defeat(hit_info: Dictionary = {}) -> Tween:
	_defeated = true  # first, so a held reaction goes straight into the death clip
	end_body_cues()
	_stagger_loop = &""
	_charge_loop = &""
	_set_floor_mark(Color.TRANSPARENT)
	_release_look()
	if _aura != null:
		_aura.stop()
	if _companion != null:
		_companion.leave()
	if _face != null:
		_face.on_moment(&"defeat")
	set_ring(Color.TRANSPARENT)
	_pick_area.input_ray_pickable = false
	var tween := _track_move(create_tween())
	_defeat_tween = tween
	var hold := _config.defeat_duration
	var clip: StringName = &""
	if _motion != null:
		_motion.defeat()
		var style := _skin.motion_style
		if fx != null:
			fx.dust(global_position, style.dust_color, 14)  # tune-ok
		hold = maxf(hold, style.defeat_time)
	else:
		var death_ctx := hit_info.duplicate()
		death_ctx[&"holder_id"] = _holder_id
		_with_weapon(death_ctx)
		clip = _existing_clip(AnimationResolver.resolve(_map, &"death", death_ctx))
		if clip == &"" and _has_clip(&"defeat"):
			clip = _clips[&"defeat"]
		if hit_info.get(&"move_kind") in [&"heavy", &"ultimate"] and moment_clip(&"defeat_heavy") != &"":
			clip = moment_clip(&"defeat_heavy")
		if clip != &"":
			_set_blend(&"defeat")
			_readying = false
			_anim.play(clip)
			_switch_started()
			_anim.get_animation(clip).loop_mode = Animation.LOOP_NONE
			hold = maxf(hold, _anim.get_animation(clip).length)
	if _skin != null:
		play_moment_fx(_skin.defeat_fx)
	if _dissolves:
		if _skin != null and _skin.defeat_drop > 0.0:  # the clip ends in the air: bring the body down
			var wait := hold * _config.defeat_drop_start_share
			tween.tween_property(_body, "position:y", -_skin.defeat_drop * _anchor_mult, hold - wait) \
					.set_delay(wait).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			tween.tween_interval(hold)
		tween.tween_callback(_begin_dissolve)
		tween.tween_method(_dissolve.set_amount, 0.0, 1.0, _config.dissolve_duration)
		if _blob_shadow() != null:
			tween.parallel().tween_property(_blob_shadow(), "transparency", 1.0, _config.dissolve_duration)
	elif _motion == null and clip == &"":
		# A hero's capsule has nothing to play: it fades out.
		tween.set_parallel()
		tween.tween_interval(hold)
		for mat in [_material, _visor_material]:
			if mat != null:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				tween.tween_property(mat, "albedo_color:a", 0.0, _config.defeat_duration)
		tween.set_parallel(false)
	else:
		tween.tween_interval(hold)
	tween.tween_callback(_body.hide)
	return tween


func _begin_dissolve() -> void:
	_dissolve.begin(body_meshes(), _config.dissolve_edge_color, _config.dissolve_edge_width, _config.dissolve_cell_size)
	if _glow_light != null:
		_glow_light.light_energy = 0.0  # a boss's phase light goes out with the body


## The soft blob under the feet (EffectsPlayer.add_blob_shadow), or null.
func _blob_shadow() -> GeometryInstance3D:
	return get_meta(&"blob_shadow") as GeometryInstance3D if has_meta(&"blob_shadow") else null


## A revived or reused view: stops the defeat and shows the body solid and standing again.
func restore_body() -> void:
	if _defeat_tween != null:
		_defeat_tween.kill()
		_defeat_tween = null
	_dissolve.restore()
	end_body_cues()
	_reset_reaction()  # a killing blow left it where it was pushed
	_body.position.y = 0.0
	_defeated = false
	if _blob_shadow() != null:
		_blob_shadow().transparency = 0.0
	for mat in [_material, _visor_material]:
		if mat != null:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			mat.albedo_color.a = 1.0  # tune-ok
	_body.show()
	_pick_area.input_ray_pickable = true
	if _companion != null:
		_companion.come_back()
	if _motion != null:
		_motion.reset()
	if _anim != null:
		_set_blend(&"")
		_play_idle()


func _on_pick_input(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape: int) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
