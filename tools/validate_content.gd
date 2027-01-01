extends SceneTree
## Content validation: loads every resource under res://content and checks it
## with ContentValidator (game/content/content_validator.gd). Prints one line
## per problem and exits 1 if there are any.
## Run through tools/verify.sh, or:
##   tools/godot.sh headless --script res://tools/validate_content.gd

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const SoleHeight := preload("res://tools/anim/sole_height.gd")


func _initialize() -> void:
	_run.call_deferred()  # after the first frame starts: the floor check puts models in the scene tree


func _run() -> void:
	var registry := ContentRegistry.new()
	var circles := SkinData.file_circles(registry.skin_files())
	for p in circles:
		printerr("validate_content: PROBLEM: %s" % p)
	if not circles.is_empty():
		print("validate_content: stopped, the files in a circle cannot be loaded")
		quit(1)
		return
	registry.load_all(ResourceLoader.CACHE_MODE_IGNORE)
	var problems := ContentValidator.validate(registry.all_resources())
	problems.append_array(_look_problems(registry))
	problems.append_array(_menu_place_problems())
	problems.append_array(_collection_problems())
	problems.append_array(await _floor_problems(registry))
	for path in registry.failed_paths:
		problems.append("could not load %s" % path)
	for p in problems:
		printerr("validate_content: PROBLEM: %s" % p)
	for w in ContentValidator.warnings:
		print("validate_content: guideline note: %s" % w)
	print("validate_content: %d files checked, %d problems" % [
		registry.all_resources().size() + registry.failed_paths.size(), problems.size()])
	quit(1 if problems.size() > 0 else 0)


## The Collection's shelf and hero page.
func _collection_problems() -> Array[String]:
	var c := load(CollectionConfig.PATH) as CollectionConfig
	if c == null:
		return ["%s is not a CollectionConfig" % CollectionConfig.PATH]
	return c.validate()


## The place behind the menus: times above 0, four places to stand, every camera spot.
func _menu_place_problems() -> Array[String]:
	var out: Array[String] = []
	var c := load(MenuPlaceConfig.PATH) as MenuPlaceConfig
	if c == null:
		return ["%s is not a MenuPlaceConfig" % MenuPlaceConfig.PATH]
	for field: String in ["go_time", "back_time", "drift_time", "tint_time", "figure_up_time", "figure_fade_time",
			"fov", "pool_metres", "sky_metres"]:
		if float(c.get(field)) <= 0.0:
			out.append("menu_place: %s must be above 0" % field)
	if c.places.size() != 4:
		out.append("menu_place: needs four places, has %d" % c.places.size())
	if c.hero_place < 0 or c.hero_place >= c.places.size():
		out.append("menu_place: hero_place is not one of the places")
	for spot: StringName in [&"menu", &"pick", &"page", &"line_up", &"moves", &"weapon"]:
		if not c.spots.has(spot):
			out.append("menu_place: no camera spot %s" % spot)
	return out


## Every body profile that does not float: with its floor_offset applied, the soles in the first frame of the idle clip
## stand within BodyProfile.FLOOR_TOLERANCE of the floor. The idle comes from a skin that uses the profile's model.
func _floor_problems(registry: ContentRegistry) -> Array[String]:
	var out: Array[String] = []
	var configs := registry.all_of(&"BattlePresentationConfig")
	var config: BattlePresentationConfig = configs[0] as BattlePresentationConfig if not configs.is_empty() else null
	for res in registry.all_of(&"BodyProfile"):
		var p := res as BodyProfile
		if p.floats:
			continue
		var skin: SkinData = null
		for s in registry.all_of(&"SkinData"):
			var worn := (s as SkinData).worn()
			if worn.model_scene != null and worn.model_scene.resource_path == p.model_scene:
				skin = worn
				break
		if skin == null:
			continue  # no skin shows this body yet, so there is no idle to measure
		var model := skin.model_scene.instantiate() as Node3D
		root.add_child(model)
		await process_frame
		var anim := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var sole: float = SoleHeight.idle_sole(model, SoleHeight.idle_clip(skin, config, anim))["idle"] - p.floor_offset
		model.free()
		if absf(sole) > BodyProfile.FLOOR_TOLERANCE:
			out.append("body profile %s: with floor_offset %.3f the soles stand %.1f cm %s the floor in the idle; run tools/anim/measure_soles.sh --write=1 (or set floats = true if it hovers on purpose)" % [
				p.id, p.floor_offset, absf(sole) * 100.0, "above" if sole > 0.0 else "below"])
	return out


## Checks for the look fields (weapons, effect styles, motion styles). Kept here,
## apart from ContentValidator, which holds the gameplay rules.
## Timeline cues that name a named effect (vfx, tell) or a sound (sfx) that does not exist: the cue would do nothing.
static func cue_name_problems(timelines: Array, vfx_configs: Array, sound_keys: Dictionary) -> Array[String]:
	var named := {}
	for config: VfxConfig in vfx_configs:
		named.merge(config.named_effects)
	var out: Array[String] = []
	for timeline: MoveTimeline in timelines:
		for cue in timeline.cues:
			if cue == null or cue.name.is_empty():
				continue
			if (cue.kind == &"vfx" or cue.kind == &"tell") and not named.has(cue.name):
				out.append("timeline %s: %s cue names %s, which is not in the vfx named effects" % [timeline.id, cue.kind, cue.name])
			elif cue.kind == &"sfx" and not sound_keys.has(cue.name):
				out.append("timeline %s: sfx cue names %s, which is not in the audio map" % [timeline.id, cue.name])
	return out


## What stops a companion cue from playing on `skin`: nobody to send, or a clip the model does not have.
static func companion_problems(cue: TimelineCue, skin: SkinData) -> PackedStringArray:
	var out := PackedStringArray()
	if skin.companion == null or skin.companion.model_scene == null:
		out.append("a companion cue, but the skin has no companion")
		return out
	var model := skin.companion.model_scene.instantiate()
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var clips := Array(player.get_animation_list()) if player != null else []
	for words in CompanionPath.parse(cue.path).clips:
		if words != null and ClipWords.full_name(words.name, clips).is_empty():
			out.append("the companion has no clip '%s'. It has: %s" % [words.name, ", ".join(clips)])
	model.free()
	return out


## A skin's own timelines against what its character has. Problems: a `face` cue asks for an expression the face
## lacks. Notes (the move plays on without it): the character has no moving face, or a `prop` or `set` cue finds no scene.
## `owners`: skin id -> the ids of the characters and enemies that wear it.
static func skin_cue_problems(skins: Array, faces: Array, owners: Dictionary, prop_dir := PropCueConfig.SCENES, set_dir := StageSet.SCENES) -> Array[String]:
	var out: Array[String] = []
	for written: SkinData in skins:
		var skin := written.worn()
		var face: FaceSet = null
		for expressions: FaceExpressions in faces:
			face = expressions.set_for_any(skin.lineage_ids()) if face == null else face
		var noted := {}
		for pair: Array in [["repeat_timelines", skin.repeat_timelines, skin.timelines], ["repeat_move_anims", skin.repeat_move_anims, skin.move_anims]]:
			for key in pair[1]:
				if not pair[2].has(key):
					out.append("skin %s: %s[%s] has no normal entry: a repeat look needs the first one" % [skin.id, pair[0], key])
		for key in skin.repeat_timelines:
			if not skin.repeat_timelines[key] is MoveTimeline:
				out.append("skin %s: repeat_timelines[%s] is not a MoveTimeline" % [skin.id, key])
		for timeline in skin.timelines.values() + skin.repeat_timelines.values():
			for cue: TimelineCue in (timeline as MoveTimeline).cues if timeline is MoveTimeline else []:
				if cue != null and cue.kind == &"companion":
					for problem in companion_problems(cue, skin):
						out.append("skin %s: timeline %s, frame %d: %s" % [skin.id, timeline.id, cue.frame, problem])
				if cue == null or cue.name.is_empty():
					continue
				var where := "skin %s: timeline %s, frame %d" % [skin.id, timeline.id, cue.frame]
				if cue.kind == &"face" and (face == null or face.library == null):
					noted["skin %s: timeline %s has face cues, but this character's face cannot move, so they do nothing" % [skin.id, timeline.id]] = true
				elif cue.kind == &"face" and not face.can_show(cue.name):
					out.append("%s: this face has no expression '%s'. It has: %s" % [where, cue.name, face.known_words()])
				elif cue.kind == &"face" and (cue.strength < face.min_strength or cue.strength > 1.0):
					out.append("%s: strength %s is outside %s to 1" % [where, cue.strength, face.min_strength])
				elif cue.kind == &"prop":
					for owner: StringName in owners.get(skin.id, []):
						var thing := PropCueConfig.scene_path(cue.name, owner, prop_dir)
						if not thing.is_empty():
							for problem in PropCueConfig.clip_problems(cue, thing):
								out.append("%s: %s" % [where, problem])
						else:
							noted["%s: the prop '%s' has no scene yet, so nothing shows. Make %s/%s_%s.tscn, or %s.tscn for everybody" % [where, cue.name, prop_dir, owner, cue.name, cue.name]] = true
				elif cue.kind == &"set":
					for owner: StringName in owners.get(skin.id, []):
						var file := StageSet.scene_path(cue.name, owner, set_dir)
						if file.is_empty():
							noted["%s: the set '%s' has no scene yet, so nothing shows. Make %s/%s_%s.tscn, or %s.tscn for everybody" % [where, cue.name, set_dir, owner, cue.name, cue.name]] = true
							continue
						for problem in StageSet.problems_of(load(file), SetPath.parse(cue.path)):
							out.append("%s: the set '%s' cannot play: %s" % [where, cue.name, problem])
		ContentValidator.warnings.append_array(PackedStringArray(noted.keys()))
	return out


## Problems with `mesh_shown_in`: a mesh or a clip the model lacks.
static func mesh_shown_problems(skin: SkinData, clips: PackedStringArray, meshes: PackedStringArray) -> Array[String]:
	var out: Array[String] = []
	for mesh_name in skin.mesh_shown_in:
		if not meshes.has(String(mesh_name)):
			out.append("skin %s: mesh_shown_in: the model has no mesh '%s'" % [skin.id, mesh_name])
		for clip in skin.mesh_shown_in[mesh_name]:
			if not clips.has(String(clip)):
				out.append("skin %s: mesh_shown_in[%s]: the model has no clip '%s'" % [skin.id, mesh_name, clip])
	return out


## Problems with `repeat_move_anims`: an entry without clips, and a clip `has_clip` says the model lacks.
## `has_clip` as in SkinData.moment_problems().
static func repeat_clip_problems(skin: SkinData, has_clip := Callable()) -> Array[String]:
	var out: Array[String] = []
	for key in skin.repeat_move_anims:
		var clips = skin.repeat_move_anims[key]
		if not clips is Array or clips.is_empty():
			out.append("skin %s: repeat_move_anims[%s] names no clip" % [skin.id, key])
			continue
		for clip in clips:
			if has_clip.is_valid() and not has_clip.call(StringName(clip)):
				out.append("skin %s: repeat_move_anims[%s]: the model has no clip '%s'" % [skin.id, key, clip])
	return out


## Skin id -> the ids of the characters and enemies that wear it.
static func _skin_owners(registry: ContentRegistry) -> Dictionary:
	var out := {}
	for who in registry.all_of(&"CharacterData") + registry.all_of(&"EnemyData"):
		var worn: Array = (who.skins + [who.default_skin]) if who is CharacterData else [who.skin]
		for skin: SkinData in worn:
			if skin != null and not who.id in out.get_or_add(skin.id, []):
				out[skin.id].append(who.id)
	return out


## The holds of a big weapon, and every `steer` cue of the skin's timelines that asks for one the skin does not have.
static func _steer_problems(skin: SkinData) -> Array[String]:
	var out: Array[String] = []
	if skin.weapon_holds != null:
		for p in skin.weapon_holds.validate():
			out.append("skin %s: %s" % [skin.id, p])
		var left := skin.weapon_holds.hand == WeaponHolds.Hand.LEFT
		if (skin.offhand_weapon_scene if left else skin.weapon_scene) == null:
			out.append("skin %s: weapon_holds is set but the skin has no weapon in the %s hand" % [skin.id, "left" if left else "right"])
	for timeline in skin.timelines.values() + skin.repeat_timelines.values():
		for cue: TimelineCue in (timeline as MoveTimeline).cues if timeline is MoveTimeline else []:
			if cue == null or cue.kind != &"steer":
				continue
			var where := "skin %s: timeline %s, steer cue at frame %d" % [skin.id, timeline.id, cue.frame]
			if skin.weapon_holds == null:
				out.append("%s: the skin has no weapon_holds" % where)
				continue
			for p in skin.weapon_holds.missing(SteerPath.parse(cue.path)):
				out.append("%s: %s" % [where, p])
	return out


## The skins whose hero has a shared move that plays ready-made effects (WeightRecipes): skin id -> true.
static func _recipe_skins(registry: ContentRegistry) -> Dictionary:
	var out := {}
	for who: CharacterData in registry.all_of(&"CharacterData"):
		for skin: SkinData in who.skins + [who.default_skin]:
			for move: MoveData in [who.basic, who.light, who.heavy, who.ultimate]:
				var timeline := registry.timeline_for(skin.worn(), move) if skin != null else null
				if timeline != null and timeline.weight_recipe:
					out[skin.id] = true
	return out


## Energy gathers in the attacker's hand, so the model needs a bone the effects know as one.
static func _hand_problems(skin: SkinData, picks: FxPicks) -> Array[String]:
	if skin.model_scene == null or picks == null:
		return []
	var model: Node = skin.model_scene.instantiate()
	var found := model.find_children("*", "Skeleton3D", true, false).any(func(rig: Skeleton3D) -> bool:
		return picks.hand_bones.any(func(bone: StringName) -> bool: return rig.find_bone(bone) >= 0))
	model.free()
	if found:
		return []
	return ["skin %s: its shared moves load energy in the hand, but the model has none of the bones %s (hand_bones in %s)" % [skin.id, picks.hand_bones, FxPicks.PATH]]


func _look_problems(registry: ContentRegistry) -> Array[String]:
	var picks := load(FxPicks.PATH) as FxPicks
	var recipe_skins := _recipe_skins(registry)
	var out: Array[String] = skin_cue_problems(registry.all_of(&"SkinData"), registry.all_of(&"FaceExpressions"), _skin_owners(registry))
	for res in registry.all_of(&"SkinData"):
		var skin := (res as SkinData).worn()  # what the game shows, so a skin with a base need not repeat anything
		var muzzles := 0
		var weapons := 0
		for scene in [skin.weapon_scene, skin.offhand_weapon_scene]:
			if scene != null:
				weapons += 1
				var weapon: Node = scene.instantiate()
				if weapon.find_child("Muzzle", true, false) != null:
					muzzles += 1
				weapon.free()
		if skin.traced_pair != null:
			for scene in [skin.traced_pair.right_weapon, skin.traced_pair.left_weapon]:
				var weapon: Node = scene.instantiate() if scene != null else null
				if weapon != null and weapon.find_child("Muzzle", true, false) == null:
					out.append("skin %s: the traced weapon %s has no Marker3D named Muzzle" % [skin.id, scene.resource_path])
				if weapon != null:
					weapon.free()
		if skin.changed_look != null and skin.model_scene != null:
			for p in skin.changed_look.validate(PackedStringArray(_model_clips(skin)), _model_meshes(skin)):
				out.append("skin %s: %s" % [skin.id, p])
		out.append_array(_steer_problems(skin))
		if weapons > 0 and muzzles == 0:
			out.append("skin %s: no held weapon has a Marker3D named Muzzle" % skin.id)
		if not skin.weapon_shown_in.is_empty() and weapons == 0:
			out.append("skin %s: weapon_shown_in is set but the skin has no weapon" % skin.id)
		for kind in skin.weapon_shown_in:
			if not MoveData.Kind.values().has(kind):
				out.append("skin %s: weapon_shown_in has unknown move kind %d" % [skin.id, kind])
		if not skin.mesh_shown_in.is_empty():
			out.append_array(mesh_shown_problems(skin, PackedStringArray(_model_clips(skin)), _model_meshes(skin)))
		if skin.model_scale < 0.0:
			out.append("skin %s: model_scale is negative" % skin.id)
		if skin.front_depth < 0.0:
			out.append("skin %s: front_depth is negative (metres from centre to front, 0 = human)" % skin.id)
		if skin.skirt_physics != null:
			for p in skin.skirt_physics.validate():
				out.append("skin %s: %s" % [skin.id, p])
			if skin.model_scene != null:  # every bone the cloth names must be in the model (a wrong name means no physics, silently)
				var model: Node = skin.model_scene.instantiate()
				var skeletons := model.find_children("*", "Skeleton3D", true, false)
				if not skeletons.is_empty():
					for p in skin.skirt_physics.missing_bones(skeletons[0] as Skeleton3D):
						out.append("skin %s: skirt physics names bone %s, which the model does not have" % [skin.id, p])
					for p in skin.skirt_physics.chains_outside_root(skeletons[0] as Skeleton3D):
						out.append("skin %s: skirt physics chain %s ends outside its root bone's subtree" % [skin.id, p])
				model.free()
		for moment_fx: MomentFx in [skin.appear_fx, skin.defeat_fx]:
			if moment_fx != null:
				for p in moment_fx.validate():
					out.append("skin %s: %s" % [skin.id, p])
		if skin.fx_palette != null:
			for color_name in ElementFxLook.COLORS:
				if not skin.fx_palette.has_color(color_name):
					out.append("skin %s: fx_palette has no %s colour" % [skin.id, color_name])
		if skin.recipe_palette != &"" and picks != null and not picks.palettes.has(skin.recipe_palette):
			out.append("skin %s: recipe_palette '%s' is not on the list %s" % [skin.id, skin.recipe_palette, picks.palettes.keys()])
		if recipe_skins.has(skin.id):
			out.append_array(_hand_problems(skin, picks))
		if skin.aura != null:
			for p in skin.aura.validate():
				out.append("skin %s: %s" % [skin.id, p])
			if skin.model_scene != null:
				var body: Node = skin.model_scene.instantiate()
				var rigs := body.find_children("*", "Skeleton3D", true, false)
				if not rigs.is_empty():
					for p in skin.aura.missing_bones(rigs[0] as Skeleton3D):
						out.append("skin %s: aura names bone %s, which the model does not have" % [skin.id, p])
				body.free()
		if skin.toon_preset != null:
			out.append_array(_toon_skin_problems(skin))
		if skin.recolour != null:
			for p in skin.recolour.problems(skin.toon_preset):
				out.append("skin %s: %s" % [skin.id, p])
		var timeline_clips := _timeline_clips(skin)
		if not skin.moments.is_empty() or not skin.recover_clips.is_empty() or not skin.clip_cameras.is_empty() \
				or not skin.clip_ends.is_empty() or not timeline_clips.is_empty() or not skin.repeat_move_anims.is_empty():
			var clips := _model_clips(skin)
			var has_clip := (func(clip: StringName) -> bool: return clips.has(clip)) if skin.model_scene != null else Callable()
			for p in skin.moment_problems(has_clip) + skin.recover_problems(has_clip) + skin.clip_camera_problems(has_clip) \
					+ skin.clip_end_problems(has_clip) + skin.ready_pose_problems(has_clip):
				out.append("skin %s: %s" % [skin.id, p])
			if has_clip.is_valid():
				for clip in timeline_clips:
					if not has_clip.call(clip):
						out.append("skin %s: a timeline clip cue names %s, which the model does not have" % [skin.id, clip])
			for p in repeat_clip_problems(skin, has_clip):
				out.append(p)
		for key in skin.move_effect_styles:
			if not skin.move_effect_styles[key] is EffectStyle:
				out.append("skin %s: move_effect_styles[%s] is not an EffectStyle" % [skin.id, key])
	for res in registry.all_of(&"ToonPreset"):
		for p in (res as ToonPreset).validate():
			out.append("toon preset %s: %s" % [(res as ToonPreset).id, p])
	var sound_keys := {}
	for res in registry.all_of(&"AudioMap"):
		for e in (res as AudioMap).sounds:
			if e != null:
				sound_keys[e.key] = true
	for res in registry.all_of(&"SkinData"):
		var skin := (res as SkinData).worn()  # what the game shows, so a skin with a base need not repeat anything
		var wanted: Array = []
		for own in [skin.defeat_sound, skin.hurt_sound, skin.hurt_heavy_sound]:
			if not own.is_empty():
				wanted.append(own)
		for moment_fx: MomentFx in [skin.appear_fx, skin.defeat_fx]:
			if moment_fx != null and not moment_fx.sound.is_empty():
				wanted.append(moment_fx.sound)
		for table in [skin.move_swing_sounds, skin.move_hit_sounds, skin.move_voice_sounds]:
			for move_id in table:
				wanted.append(StringName(table[move_id]))
		for key in wanted:
			if not sound_keys.has(key):
				out.append("skin %s: sound key %s is not in the audio map" % [skin.id, key])
	out.append_array(cue_name_problems(registry.all_of(&"MoveTimeline"), registry.all_of(&"VfxConfig"), sound_keys))
	for res in registry.all_of(&"EffectStyle"):
		var style := res as EffectStyle
		if style.flash_time <= 0.0 or style.tracer_time <= 0.0 or style.slash_time <= 0.0 or style.glob_time <= 0.0 or style.ring_time <= 0.0:
			out.append("effect style %s: a time is 0 or less" % style.id)
		if style.hit_scene_scale <= 0.0:
			out.append("effect style %s: hit_scene_scale is 0 or less" % style.id)
		if style.scene_only and style.hit_scene == null:
			out.append("effect style %s: scene_only needs a hit_scene" % style.id)
		if style.hit_scene != null:
			var probe := style.hit_scene.instantiate()
			if not probe is SceneFx or (probe as SceneFx).look == null:
				out.append("effect style %s: hit_scene must be a SceneFx with a look" % style.id)
			probe.free()
	for res in registry.all_of(&"FeedbackLibrary"):
		for p in (res as FeedbackLibrary).validate():
			out.append(p)
	for res in registry.all_of(&"SceneFxLook"):
		for p in (res as SceneFxLook).validate():
			out.append(p)
	for res in registry.all_of(&"ScreenFxLook"):
		for p in (res as ScreenFxLook).validate():
			out.append(p)
	for res in registry.all_of(&"SplashCardLook"):
		for p in (res as SplashCardLook).validate():
			out.append(p)
	for res in registry.all_of(&"BattlePresentationConfig"):
		var cfg := res as BattlePresentationConfig
		if cfg.default_hero_style == null or cfg.default_enemy_style == null:
			out.append("presentation %s: default_hero_style / default_enemy_style missing" % cfg.id)
		if cfg.close_up != null:
			out.append_array(cfg.close_up.validate())
	for res in registry.all_of(&"FaceCutin"):
		out.append_array((res as FaceCutin).validate())
	for res in registry.all_of(&"MotionSmoothing"):
		out.append_array((res as MotionSmoothing).validate())
	for res in registry.all_of(&"HeadLookConfig"):
		out.append_array((res as HeadLookConfig).validate())
	for res in registry.all_of(&"BreathData"):
		out.append_array(_breath_problems(res as BreathData, registry))
	for res in registry.all_of(&"ClipMarks"):
		for p in (res as ClipMarks).validate():
			out.append(p)
	for res in registry.all_of(&"MotionLimits"):
		out.append_array((res as MotionLimits).validate())
	for res in registry.all_of(&"FitLimits"):
		out.append_array(_fit_exempt_problems(res as FitLimits, registry.all_of(&"BodyProfile")))
		out.append_array((res as FitLimits).validate())
	for res in registry.all_of(&"HsrGuessLimits"):
		out.append_array((res as HsrGuessLimits).validate())
	for res in registry.all_of(&"ArcherBowLook"):
		out.append_array((res as ArcherBowLook).validate())
	for res in registry.all_of(&"MoveBackdrop"):
		out.append_array((res as MoveBackdrop).validate())
	out.append_array(BodyTypes.check_all(registry.all_of(&"BodyTypes"), registry.all_of(&"BodyProfile"), registry.all_of(&"ClipSuits")))
	out.append_array(_shared_move_problems(registry))
	return out


## The shared move library (docs/pipeline/shared-moves.md): the catalog against the body types, the profiles, the
## clip libraries and the workshop's moments, and the sets against the catalog.
func _shared_move_problems(registry: ContentRegistry) -> Array[String]:
	var out: Array[String] = []
	var types: BodyTypes = null
	if not registry.all_of(&"BodyTypes").is_empty():
		types = registry.all_of(&"BodyTypes")[0] as BodyTypes
	var catalogs := registry.all_of(&"SharedMoveCatalog")
	if catalogs.size() > 1:
		out.append("shared moves: more than one catalog file; there must be one (content/shared_moves/catalog.tres)")
	var catalog: SharedMoveCatalog = catalogs[0] as SharedMoveCatalog if not catalogs.is_empty() else null
	if catalog != null:
		out.append_array(catalog.validate(types, registry.all_of(&"BodyProfile")))
		for look in registry.all_of(&"WorkshopLook"):
			for m in catalog.moments:
				if not (look as WorkshopLook).moment_ids.has(m):
					out.append("shared moves: the moment %s is not one of the workshop's moments" % m)
	for res in registry.all_of(&"SharedMoveSets"):
		if catalog == null:
			out.append("shared move sets exist but content/shared_moves/catalog.tres is missing")
		out.append_array((res as SharedMoveSets).validate(catalog))
	return out


## Problems with the breath layer: what it says itself, and rows for a skin or clip that doesn't exist.
func _breath_problems(breath: BreathData, registry: ContentRegistry) -> Array[String]:
	var out: Array[String] = []
	out.append_array(breath.validate())
	var named := {}
	for table: Dictionary in [breath.skins, breath.pauses]:
		for skin_id: StringName in table:
			named[skin_id] = (named.get(skin_id, []) as Array) + (table[skin_id] as Dictionary).keys()
	for skin_id: StringName in named:
		var skin := registry.find(&"SkinData", skin_id) as SkinData
		if skin == null:
			out.append("breath: there is no skin %s" % skin_id)
			continue
		var clips := _model_clips(skin.worn())
		for clip: StringName in named[skin_id]:
			if not clips.has(clip):
				out.append("breath: skin %s has no clip %s" % [skin_id, clip])
	return out


## The body_exempt patterns of fit_limits against what each character really has: no pattern may match one of
## the character's humanoid body bones (by the real bone name in its skeleton) or a material listed as body for
## it in body_named_materials. (FitLimits.validate() checks the pattern shape and the humanoid names.)
func _fit_exempt_problems(lim: FitLimits, profiles: Array) -> Array[String]:
	var out: Array[String] = []
	for cid in lim.body_exempt:
		var pats: PackedStringArray = lim.body_exempt[cid]
		var body_mats: PackedStringArray = lim.body_named_materials.get(cid, PackedStringArray())
		for pat in pats:
			for m in body_mats:
				if m.matchn(pat):
					out.append("fit limits %s: body_exempt pattern '%s' for %s matches the body material %s" % [lim.id, pat, cid, m])
		var scene: PackedScene = null
		for p in profiles:
			if (p as BodyProfile).id == cid:
				scene = load((p as BodyProfile).model_scene) as PackedScene
		if scene == null:
			out.append("fit limits %s: body_exempt names character %s, which has no body profile with a model scene" % [lim.id, cid])
			continue
		var model: Node = scene.instantiate()
		var skeletons := model.find_children("*", "Skeleton3D", true, false)
		if skeletons.is_empty():
			out.append("fit limits %s: the model of %s has no skeleton to check body_exempt against" % [lim.id, cid])
		else:
			var rig := PoseLib.new()
			if rig.setup(skeletons[0] as Skeleton3D, "") == "":
				for h in rig.hmap:
					var bone_name: String = rig.names[rig.hmap[h]]
					for pat in pats:
						if bone_name.matchn(pat):
							out.append("fit limits %s: body_exempt pattern '%s' for %s matches the body bone %s (%s)" % [lim.id, pat, cid, bone_name, h])
		model.free()
	return out


## The clips the `clip` cues of the skin's own timelines play.
func _timeline_clips(skin: SkinData) -> Array[StringName]:
	var out: Array[StringName] = []
	for value in skin.timelines.values() + skin.repeat_timelines.values():
		var timeline := value as MoveTimeline
		if timeline == null:
			continue
		for cue in timeline.cues:
			if cue != null and cue.kind == &"clip" and not cue.name.is_empty() and not out.has(cue.name):
				out.append(cue.name)
	return out


## The names of the meshes of a skin's model.
func _model_meshes(skin: SkinData) -> PackedStringArray:
	var out := PackedStringArray()
	var model := skin.model_scene.instantiate()
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		out.append(mesh.name)
	model.free()
	return out


## Every clip name (`library/clip`) the skin's model has, from the animation players inside its scene.
func _model_clips(skin: SkinData) -> Array[StringName]:
	var out: Array[StringName] = []
	if skin.model_scene == null:
		return out
	var model: Node = skin.model_scene.instantiate()
	for player in model.find_children("*", "AnimationPlayer", true, false):
		for clip in (player as AnimationPlayer).get_animation_list():
			out.append(StringName(clip))
	model.free()
	return out


## A skin's toon preset must name only meshes its model (or held weapons) really has, and the
## model needs at least one match; otherwise the preset would silently do nothing.
func _toon_skin_problems(skin: SkinData) -> Array[String]:
	var out: Array[String] = []
	var names := {}  # mesh name -> how many materials the mesh has
	var bones := {}
	for scene in [skin.model_scene, skin.weapon_scene, skin.offhand_weapon_scene]:
		if scene == null:
			continue
		var root: Node = scene.instantiate()
		for mesh in root.find_children("*", "MeshInstance3D", true, false):
			var shape: Mesh = (mesh as MeshInstance3D).mesh
			var count := shape.get_surface_count() if shape != null else 0
			names[String(mesh.name)] = maxi(count, int(names.get(String(mesh.name), 0)))
		for skeleton in root.find_children("*", "Skeleton3D", true, false):
			for i in (skeleton as Skeleton3D).get_bone_count():
				bones[(skeleton as Skeleton3D).get_bone_name(i)] = true
		root.free()
	# The preset itself too: the registry never sees one with no id or one written inside the skin file.
	for p in skin.toon_preset.validate():
		out.append("skin %s: toon preset: %s" % [skin.id, p])
	for surface in skin.toon_preset.surfaces:
		if surface != null and not names.has(surface.mesh_name):
			out.append("skin %s: toon preset surface '%s' matches no mesh in the model or weapons" % [skin.id, surface.mesh_name])
		elif surface != null and surface.surface_index >= int(names[surface.mesh_name]):
			out.append("skin %s: toon preset surface '%s' asks for material %d, the mesh has %d" % [skin.id, surface.mesh_name, surface.surface_index, names[surface.mesh_name]])
	var preset := skin.toon_preset
	if preset.has_face() and not preset.head_bone.is_empty() and not bones.has(String(preset.head_bone)):
		out.append("skin %s: toon preset head_bone '%s' is not a bone of the model's skeleton" % [skin.id, preset.head_bone])
	return out
