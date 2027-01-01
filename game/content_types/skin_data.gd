class_name SkinData
extends Resource
## How a character or enemy looks. Pure looks: a skin never changes stats.

@export var id: StringName
@export var display_name: String
## The hero's name on the ultimate's name banner while this look is worn. Empty = the hero's own name.
@export var hero_name: String
## The skin this one is a variant of. Every field left at its default here comes from the base; a table (moments,
## move_anims, timelines...) is joined entry by entry, this skin's own entry winning. Read a skin through worn().
@export var base: SkinData
## Names of fields this skin takes from itself although they hold the default value ("no aura", for a base that has one).
## A field that differs from its default wins without being listed here.
@export var keep_own: Array[StringName] = []
## Color of the placeholder capsule until real models exist.
@export var placeholder_color: Color = Color.WHITE
## Optional 3D model scene. When empty the battle scene uses a capsule.
@export var model_scene: PackedScene
## Optional portrait for menus and the turn-order strip.
@export var portrait: Texture2D
## Where the face is in the portrait, from the brows to the chin, as shares of the picture (x, y, width, height). The
## menus' leaning tiles bring every face to the same size and height with it. Empty = the picture fills the tile.
@export var portrait_face: Rect2
## False keeps the model's own textures (no color tint toward placeholder_color).
@export var tint_model: bool = true

@export_group("Look overrides (presentation)")
## Own scale for the model (0 = the config's model_scale). Handy for enemy placeholder models.
@export var model_scale: float = 0.0
## Size of the whole unit on the battlefield (model, pick area, name tag, number and effect heights). 1 = normal.
@export var body_scale: float = 1.0
## Metres from the body's centre to its front (torso and legs, idle pose, at its final size; not wings or weapons).
## A hero running up stops that much further off than at a human (body_cues.tres human_front_depth). 0 = human.
@export var front_depth: float = 0.0  # tune-ok
## Boss look per phase: index 0 is the opening, 1 the first BossPhase, and so on (the last repeats).
## The color's alpha is how strongly it tints the model. Empty = no tint.
@export var phase_tints: Array[Color] = []
## Strength of a colored light on the unit per phase, same indexing as phase_tints.
@export var phase_glow: Array[float] = []
## Color of a floor sigil under the unit per phase, same indexing (alpha 0 or empty = none).
@export var phase_floor: Array[Color] = []
## Thin glowing edge round the body per phase, same indexing (toon meshes only): rgb may go above 1, alpha is
## its strength. Empty = none.
@export var phase_rims: Array[Color] = []
## How much stronger the glowing parts (ToonSurface.glow_key) are per phase (1 = as authored).
@export var phase_emit: Array[float] = []
## Alpha above 0: a charged move warns with a floor ring and an edge glow of this color, not the red ball.
@export var telegraph_rim: Color = Color(0, 0, 0, 0)
## A soft light drawn behind the model (alpha = strength, clear = none): size and height of its
## middle above the feet in metres, and how far behind the model it sits.
@export var back_glow := Color.TRANSPARENT
@export var back_glow_size := Vector2.ZERO
@export var back_glow_height := 0.0
@export var back_glow_depth := 0.0
## Metres a boss stands nearer the other side than its battle slot, so a big one reads large on screen.
@export var stand_forward: float = 0.0  # tune-ok
## Optional weapon held in the right hand (a scene with a Marker3D named Muzzle).
@export var weapon_scene: PackedScene
## Fine tuning of how the weapon sits in the hand bone.
@export var weapon_offset: Vector3 = Vector3.ZERO
@export var weapon_rotation_degrees: Vector3 = Vector3.ZERO
## Optional weapon held in the left hand, same rules as weapon_scene.
## The ribbon the right-hand weapon leaves while the move's trail cue is on (B23). Empty = no trail.
@export var weapon_trail: WeaponTrailLook
@export var offhand_weapon_scene: PackedScene
@export var offhand_weapon_offset: Vector3 = Vector3.ZERO
@export var offhand_weapon_rotation_degrees: Vector3 = Vector3.ZERO
## The two weapons this body makes out of magic with a `blade` cue ("Trace On"). They are not in the hands before it.
@export var traced_pair: TracedPair
## What is different about this body once a move has changed it for good (`transforms` moves). Empty = it looks the same.
@export var changed_look: ChangedLook
## How the big weapon in the right hand is steered by itself during a move (`steer` cues): a shield, a coffin. Empty = it hangs
## in the hand as the clip turns it.
@export var weapon_holds: WeaponHolds
## Move kinds during whose clip the skin's own weapons (both hands) are shown; hidden at every other
## moment (idle, other moves, hit, defeat). Empty = always shown.
@export var weapon_shown_in: Array[MoveData.Kind] = []
## Meshes of the model itself that are drawn only during some clips: mesh name -> clip names. For a prop
## whose bone is parked in the air while he doesn't hold it. Empty = every mesh is always drawn.
@export var mesh_shown_in: Dictionary = {}
## Name of the right-hand bone the run weapon (the placeholder from the weapon bag) is attached to.
## Empty = the first of the weapon looks' fallback bone names the skeleton has. Missing bone = no weapon shown.
@export var hand_bone: StringName
## Fine tuning of how the run weapon sits in that hand (differs between skeleton families).
@export var hand_weapon_offset: Vector3 = Vector3.ZERO
@export var hand_weapon_rotation_degrees: Vector3 = Vector3.ZERO
## Clip names for this skin. Empty = the global presentation config.
@export var anim_idle: StringName
## Things this skin does now and then over its idle while it waits, and the seconds between two of them
## (from, to). Empty = only the idle.
@export var idle_variations: Array[IdleVariation] = []
@export var idle_variation_every: Vector2 = Vector2.ZERO
@export var anim_attack: StringName
@export var anim_hit: StringName
@export var anim_defeat: StringName
## Metres an enemy's body falls during its death clip, for a clip that ends in the air (0 = none).
@export var defeat_drop: float = 0.0  # tune-ok
@export var anim_ultimate: StringName
## Clips for battle moments: moment name (one of MOMENTS) -> clip name. A moment not listed here
## plays what the battle played before moments existed (the skin's hit clip, the idle...).
@export var moments: Dictionary = {}
## The way back after a move's clip: clip name -> clip that plays right after it, before the idle.
## A clip not listed settles straight into the idle.
@export var recover_clips: Dictionary = {}
## Own clips per move: move id -> Array of clip names. The index is the hit
## (0 = the action start, 1 = the second hit...); the last entry repeats.
@export var move_anims: Dictionary = {}
## Recorded cameras that go with a clip: clip name -> CameraTrack (a Star Rail ultimate camera,
## content/presentation/camera/tracks/). A timeline `clip` cue that plays the clip plays the camera with it.
@export var clip_cameras: Dictionary = {}
## Where a clip's real motion ends: clip name -> seconds into the clip. The fighter goes on to what
## follows (its recover clip, the idle) there instead of at the clip's last frame, with the usual clip
## switch fade. For clips that end in seconds of standing still, or fly the body off screen (a Star Rail
## ultimate). A clip not listed plays to its end.
@export var clip_ends: Dictionary = {}
## This hero's own stage look for the ultimate takeover (colours and lighting). Empty = the battle's.
@export var ultimate_takeover: UltimateTakeover
## Own sounds (sound keys of content/audio/). move id -> sound key played when that move starts
## (replaces the default swing / ultimate blast), move id -> sound key played on each hit (replaces
## the attack-style sound and the light / heavy impact; a crit still adds its own). Empty = defaults.
@export var move_swing_sounds: Dictionary = {}
@export var move_hit_sounds: Dictionary = {}
## move id -> voice line or shout played when that move starts, on top of its swing sound.
@export var move_voice_sounds: Dictionary = {}
## Lines at battle moments: moment name (one of VoiceRules.MOMENTS) -> sound key. A moment not listed stays quiet.
@export var moment_voice_sounds: Dictionary = {}
## Lines only said when a named hero is in the team: moment name -> {character id -> sound key}. With that hero
## there, the line stands in for the moment's ordinary one and this hero gets the word first.
@export var team_voice_sounds: Dictionary = {}
## Sound keys played when this unit takes a hit it survives: a light one, and a heavy one (anything above
## the light feedback tier). Empty = no grunt.
@export var hurt_sound: StringName
@export var hurt_heavy_sound: StringName
## Sound key played when this unit is defeated (empty = the default hero / enemy defeat sound).
@export var defeat_sound: StringName
## How this unit's attacks look (empty = the config's default for heroes or enemies).
@export var effect_style: EffectStyle
## A hero's effect colours. Its element colours (ElementFxLook.COLORS) tint the shared hit spark, the
## Weakness Break and the damage numbers of this unit's hits. Null = none of those.
@export var fx_palette: SceneFxPalette
## The colours of the ready-made effects this hero's shared moves play (WeightRecipes): a palette word of
## content/presentation/fx_picks.tres, like fire or violet. Empty = by element.
@export var recipe_palette: StringName
## Different styles for single moves: move id -> EffectStyle.
@export var move_effect_styles: Dictionary = {}
## Own move timelines (spec 07 job 3): move id -> MoveTimeline. A move not listed here gets the
## default for its kind and delivery (content/presentation/timelines/defaults.tres).
@export var timelines: Dictionary = {}
## What a move looks like from its second use in a battle on ("the joke only the first time"): move id ->
## MoveTimeline, and move id -> Array of clip names like `move_anims`. Only for a move that has a normal entry;
## a move not listed plays the same every time.
@export var repeat_timelines: Dictionary = {}
@export var repeat_move_anims: Dictionary = {}
## Optional spring-bone physics for a skirt or cape (built by the battle view when set).
@export var skirt_physics: SkirtPhysicsData
## For `wear` cues: the names of the meshes that are the skin of the face (`soot`), and the bones of the hat, which turn
## together around the first (`crooked_hat`). Empty = this body can't wear it: the battle says so once and goes on.
@export var soot_meshes: Array[StringName] = []
@export var hat_bones: Array[StringName] = []
## HSR-style toon shading for the model's meshes (build item B15). Null = the imported materials, as before.
@export var toon_preset: ToonPreset
## Other colours or pictures on the toon materials: a colour variant without a new model file. Null = as the preset says.
@export var recolour: SkinRecolour
## Fire the unit carries at every moment until it falls (AuraFx on its skeleton). Null = none.
@export var aura: AuraLook
## A second model that stands at this hero's side through the fight (a stand, a familiar). Empty = none. A skin with a base
## takes over the base's; `keep_own` with "companion" in it and this left empty = without.
@export var companion: CompanionLook
## Effect shown when the unit arrives with its wave, and when it falls. Null = none.
@export var appear_fx: MomentFx
@export var defeat_fx: MomentFx
## Effect during the victory move. Null = none.
@export var victory_fx: MomentFx
## The waiting pose of an attack that does not use the `ready_loop` one: move id -> [its loop, the link from the
## `ready_loop` pose to it, the link back]. A move not listed here waits in `ready_loop`.
@export var ready_poses: Dictionary = {}
## Procedural motion for models without a skeleton.
@export var motion_style: MotionStyle


## The battle moments a skin can give a clip to (see `moments`). Only some have a battle event yet:
## ready, ready_loop, light_hit, heavy_hit, hit_back, hit_left, hit_right, stagger_start, stagger_loop,
## stagger_recover, and for a boss charge_start, charge_loop (the held wind-up of a telegraphed
## move) and phase_change. light_hit and heavy_hit are blows from the front; the optional hit_back, hit_left and
## hit_right replace them (any tier) when the blow comes from that side of the unit. entrance
## plays as the unit arrives, victory when the battle is won; nothing plays revive yet.
## defeat_heavy is the death clip when a heavy hit or an ultimate kills.
## brace, launch, knockdown, knockdown_loop and get_up are played by a timeline's `react` cues; body_cues.tres says which
## other moment stands in when a skin has none.
const MOMENTS: Array[StringName] = [
	&"entrance", &"ready", &"ready_loop", &"light_hit", &"heavy_hit",
	&"hit_back", &"hit_left", &"hit_right",
	&"stagger_start", &"stagger_loop", &"stagger_recover", &"revive", &"victory", &"defeat_heavy",
	&"charge_start", &"charge_loop", &"phase_change",
	&"brace", &"launch", &"knockdown", &"knockdown_loop", &"get_up",
]


## The fields that are a skin's own and never come from its base.
const OWN_FIELDS: Array[StringName] = [&"id", &"display_name", &"base", &"keep_own"]
## An own entry here replaces the move on every use, so the base's look from the second use on is dropped with it.
const REPEAT_OF := {&"repeat_timelines": &"timelines", &"repeat_move_anims": &"move_anims"}

var _is_worn := false  # this object is a result of worn(), already joined with its bases


## The skin as it is worn: itself when it has no base, else a new skin joined with its base (and the base's base).
## The one place where the joining happens. No skin file is changed; the result is made fresh on every call, so an
## edited or reloaded base always counts. Keep the result, don't call this every frame.
func worn() -> SkinData:
	if base == null or _is_worn:
		return self
	var chain := lineage()
	var out := SkinData.new()
	var plain := SkinData.new()
	for i in range(chain.size() - 1, -1, -1):  # the oldest base first, this skin last
		out._put_on(chain[i], plain)
	for field in OWN_FIELDS:
		out.set(field, get(field))
	out._is_worn = true
	return out


## This skin, its base, the base's base and so on. Stops when a skin comes back (the validator reports that circle).
func lineage() -> Array[SkinData]:
	var out: Array[SkinData] = []
	var at := self
	while at != null and not out.has(at):
		out.append(at)
		at = at.base
	return out


## The name for the ultimate's name banner: this look's `hero_name`, else `fallback` (the hero's own).
static func banner_name(skin: SkinData, fallback: String) -> String:
	return skin.hero_name if skin != null and not skin.hero_name.is_empty() else fallback


## The ids to look this skin up by in data kept per skin (faces, close-ups): its own first, then its bases'.
func lineage_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for skin in lineage():
		out.append(skin.id)
	return out


## Lays everything `over` sets itself on top of what this (fresh) skin has. `plain` is an untouched skin: what differs
## from it was set.
func _put_on(over: SkinData, plain: SkinData) -> void:
	for table_name: StringName in REPEAT_OF:
		var table: Dictionary = get(table_name)
		for key in over.get(REPEAT_OF[table_name]):
			table.erase(StringName(key))
	for field in fields():
		if OWN_FIELDS.has(field):
			continue
		var value = over.get(field)
		var kept := over.keep_own.has(field)
		if value is Dictionary:
			var table := {} if kept else get(field) as Dictionary
			for key in value:
				if value[key] == null:
					table.erase(StringName(key))  # an empty entry: this skin has none, although its base does
				else:
					table[StringName(key)] = value[key]
			set(field, table)
		elif kept or value != plain.get(field):
			set(field, value.duplicate() if value is Array else value)


## The names of all fields saved in a skin file.
static func fields() -> Array[StringName]:
	var out: Array[StringName] = []
	for p: Dictionary in (SkinData as Script).get_script_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE and p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.append(StringName(p.name))
	return out


## Problems with `base` and `keep_own` of this skin as written (not its worn() result).
func base_problems() -> Array[String]:
	var out: Array[String] = []
	var chain := lineage()
	if chain[-1].base != null:
		out.append("base: goes round in a circle (%s, and back to %s)" % [", ".join(lineage_ids()), chain[-1].base.id])
	if base == null and not keep_own.is_empty():
		out.append("keep_own is set, but the skin has no base")
	for field in keep_own:
		if OWN_FIELDS.has(field) or not fields().has(field):
			out.append("keep_own: '%s' is not a field that can come from a base" % field)
	return out


## Skin files whose bases go round in a circle, as text to print. Reads only the list of files each one points at:
## loading such a file fails without saying why, and a reload that skips the cache would never end.
static func file_circles(paths: Array) -> Array[String]:
	var points_at := {}
	for path: String in paths:
		points_at[path] = []
		for dep in ResourceLoader.get_dependencies(path):
			var file := dep.get_slice("::", dep.get_slice_count("::") - 1)
			if paths.has(file):
				points_at[path].append(file)
	var out: Array[String] = []
	for path: String in paths:
		var seen := {}
		var todo: Array = points_at[path].duplicate()
		while not todo.is_empty():
			var file: String = todo.pop_back()
			if file == path:
				out.append("%s: its base goes round in a circle and comes back to itself" % path)
				break
			if not seen.has(file):
				seen[file] = true
				todo.append_array(points_at[file])
	return out


## How much deeper this body is in front than a human `human_front_depth` deep; 0 for human-sized ones.
func front_extra(human_front_depth: float) -> float:
	return maxf(front_depth - human_front_depth, 0.0) if front_depth > 0.0 else 0.0


## The clip this skin gives to `moment`, or an empty name when it has none.
func moment_clip(moment: StringName) -> StringName:
	var clip = moments.get(moment)
	if clip == null:
		clip = moments.get(String(moment))
	return StringName(clip) if clip != null else &""


## Problems with `moments`: a name that is not in MOMENTS, and a clip `has_clip` says the model lacks.
## `has_clip` is a Callable taking a clip name and returning bool; invalid = do not check the clips.
func moment_problems(has_clip: Callable = Callable()) -> Array[String]:
	var out: Array[String] = []
	for key in moments:
		if not MOMENTS.has(StringName(key)):
			out.append("moments: unknown moment name '%s' (known: %s)" % [key, ", ".join(MOMENTS)])
			continue
		var clip := StringName(moments[key])
		if clip.is_empty():
			out.append("moments[%s]: empty clip name (remove the entry instead)" % key)
		elif has_clip.is_valid() and not has_clip.call(clip):
			out.append("moments[%s]: the model has no clip '%s'" % [key, clip])
	return out


## The entry of `ready_poses` for `move_id` as [loop, link to it, link back], empty when it has none.
func ready_pose(move_id: StringName) -> Array:
	var pose = _entry(ready_poses, move_id)
	return pose if pose is Array and pose.size() == 3 else []  # tune-ok


## Problems with `ready_poses`: an entry that is not three clip names, and a clip `has_clip` says the model lacks.
## `has_clip` as in moment_problems().
func ready_pose_problems(has_clip: Callable = Callable()) -> Array[String]:
	var out: Array[String] = []
	for key in ready_poses:
		var pose = ready_poses[key]
		if not (pose is Array) or pose.size() != 3:  # tune-ok
			out.append("ready_poses[%s]: needs [loop, link to it, link back]" % key)
			continue
		for clip in pose:
			if has_clip.is_valid() and not has_clip.call(StringName(clip)):
				out.append("ready_poses[%s]: the model has no clip '%s'" % [key, clip])
	return out


## The clip that follows `clip` on the way back to idle (see `recover_clips`), or an empty name.
func recover_clip(clip: StringName) -> StringName:
	var out = recover_clips.get(clip)
	if out == null:
		out = recover_clips.get(String(clip))
	return StringName(out) if out != null else &""


## The recorded camera linked to `clip` (see `clip_cameras`), or null.
func clip_camera(clip: StringName) -> CameraTrack:
	var out = clip_cameras.get(clip)
	if out == null:
		out = clip_cameras.get(String(clip))
	return out as CameraTrack


## Problems with `clip_cameras`: an entry that is not a CameraTrack, a broken track, and a clip `has_clip`
## says the model lacks. `has_clip` as in moment_problems().
func clip_camera_problems(has_clip: Callable = Callable()) -> Array[String]:
	var out: Array[String] = []
	for key in clip_cameras:
		var track := clip_cameras[key] as CameraTrack
		if track == null:
			out.append("clip_cameras[%s]: not a CameraTrack" % key)
			continue
		for problem in track.problems():
			out.append("clip_cameras[%s]: %s" % [key, problem])
		if has_clip.is_valid() and not has_clip.call(StringName(key)):
			out.append("clip_cameras[%s]: the model has no clip '%s'" % [key, key])
	return out


## Seconds into `clip` where it hands over to what follows (see `clip_ends`), 0 = it plays to its end.
func clip_end(clip: StringName) -> float:
	var out = clip_ends.get(clip)
	if out == null:
		out = clip_ends.get(String(clip))
	return float(out) if out is float or out is int else 0.0


## Problems with `clip_ends`: a time that is not a number above 0, and a clip `has_clip` says the model
## lacks. `has_clip` as in moment_problems().
func clip_end_problems(has_clip: Callable = Callable()) -> Array[String]:
	var out: Array[String] = []
	for key in clip_ends:
		var at = clip_ends[key]
		if not (at is float or at is int) or float(at) <= 0.0:
			out.append("clip_ends[%s]: needs a time above 0 seconds" % key)
		if has_clip.is_valid() and not has_clip.call(StringName(key)):
			out.append("clip_ends[%s]: the model has no clip '%s'" % [key, key])
	return out


## Problems with `recover_clips`: an empty name, a clip that follows itself, and a clip `has_clip`
## says the model lacks. `has_clip` as in moment_problems().
func recover_problems(has_clip: Callable = Callable()) -> Array[String]:
	var out: Array[String] = []
	for key in recover_clips:
		var from := StringName(key)
		var to := StringName(recover_clips[key])
		if from.is_empty() or to.is_empty():
			out.append("recover_clips: empty clip name (remove the entry instead)")
		elif from == to:
			out.append("recover_clips[%s]: the clip follows itself" % key)
		elif has_clip.is_valid():
			for clip in [from, to]:
				if not has_clip.call(clip):
					out.append("recover_clips[%s]: the model has no clip '%s'" % [key, clip])
	return out


## The style for `move_id`: its own entry, else the skin's style, else null.
func style_for(move_id: StringName) -> EffectStyle:
	var own = move_effect_styles.get(move_id)
	if own == null:
		own = move_effect_styles.get(String(move_id))
	return (own as EffectStyle) if own != null else effect_style


## The timeline for `move_id` of this skin, or null. `repeat` = the move was already used in this battle.
func timeline_for(move_id: StringName, repeat := false) -> MoveTimeline:
	var own = _entry(repeat_timelines, move_id) if repeat else null
	if own == null:
		own = _entry(timelines, move_id)
	return own as MoveTimeline


static func _entry(table: Dictionary, move_id: StringName) -> Variant:
	var out = table.get(move_id)
	return out if out != null else table.get(String(move_id))


## The clip for hit `hit_index` of `move_id`, or an empty name when the skin has none for it.
func move_clip(move_id: StringName, hit_index: int, repeat := false) -> StringName:
	var clips = _entry(repeat_move_anims, move_id) if repeat else null
	if clips == null:
		clips = _entry(move_anims, move_id)
	if not clips is Array or clips.is_empty():
		return &""
	return StringName(clips[mini(hit_index, clips.size() - 1)])


## Problems with the idle variations (the content validator asks).
func validate_idle_variations() -> Array[String]:
	var out: Array[String] = []
	for v in idle_variations:
		out.append_array(v.validate() if v != null else ["%s: an empty idle variation" % id])
	if not idle_variations.is_empty() and (idle_variation_every.x <= 0.0 or idle_variation_every.y < idle_variation_every.x):
		out.append("%s: idle_variation_every needs seconds (from, to)" % id)
	return out
