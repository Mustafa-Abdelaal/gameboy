extends GdUnitTestSuite
## Archer's light: he throws both swords. Star Rail's own clip and the camera that belongs to it, then two blows on the enemy.

const CLIP := &"imported/Ani_PassiveSkill"


func _timeline() -> MoveTimeline:
	return load("res://content/presentation/timelines/archer_light.tres") as MoveTimeline


func _cue(kind: StringName) -> TimelineCue:
	for cue in _timeline().cues:
		if cue.kind == kind:
			return cue
	return null


func test_the_throw_plays_with_the_camera_made_for_it() -> void:
	assert_array(_timeline().validate()).is_empty()
	assert_array(_timeline().warnings()).is_empty()
	var skin := load("res://content/skins/archer_default.tres") as SkinData
	assert_array(skin.move_anims[&"archer_light"]).contains_exactly([CLIP])
	assert_str(String(_cue(&"clip").name)).is_equal(String(CLIP))
	assert_str(String((skin.clip_cameras[CLIP] as CameraTrack).id)).is_equal("archer_passiveskill")
	var library := load("res://assets/characters/archer/archer_imported.res") as AnimationLibrary
	assert_bool(library.has_animation(&"Ani_PassiveSkill")).is_true()


## The enemies stand between him and the far camera: hidden for that shot, back when it ends and before the first blow.
func test_the_enemies_are_back_when_the_far_camera_ends() -> void:
	var timeline := _timeline()
	var track := (load("res://content/skins/archer_default.tres") as SkinData).clip_cameras[CLIP] as CameraTrack
	var back := (timeline.contact_frame + _cue(&"show").frame) / float(timeline.fps)
	assert_float(back).is_equal_approx((track.frame_count() - 1) / float(track.fps), 0.05)  # two frames early, while the swords fill the picture
	assert_int(_cue(&"hide").frame).is_equal(-timeline.contact_frame)
	assert_int(_cue(&"show").frame).is_less(0)


## With the blows in turn, the first one lands when the last opening cue is over: one must stand on the contact itself.
func test_the_first_blow_waits_for_the_sword() -> void:
	var last := -1000
	for cue in _timeline().cues:
		if cue.scope == TimelineCue.Scope.MOVE:
			last = maxi(last, cue.frame)
	assert_int(last).is_equal(0)


func test_every_sword_in_the_air_is_found_and_painted() -> void:
	var scene := auto_free((load("res://content/presentation/archer_light_fx/swords_far.tscn") as PackedScene).instantiate()) as Node
	var painted := 0
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		assert_object(mesh.mesh).is_not_null()
		if mesh.material_override != null or mesh.material_overlay != null:
			painted += 1
	assert_int(painted).is_equal(30)  # two swords, each with 14 fainter copies behind it


## The ready-made effects: energy loads in both hands, fires at the throw, and thin dots are left after the second hit.
## None of them may make the move wait past the moment the camera goes home.
func test_the_energy_effects_are_on_time_and_keep_the_move_as_long_as_it_was() -> void:
	var timeline := _timeline()
	var picks := load("res://content/presentation/fx_picks.tres") as FxPicks
	var home := -1000
	for cue in timeline.cues:
		if cue.scope == TimelineCue.Scope.LAST_HIT:
			home = maxi(home, cue.frame)
	var end_seconds := (timeline.contact_frame + timeline.fallback_hit_gap_frames + home) / float(timeline.fps)
	var used: Array[StringName] = []
	for entry: FxScheduleEntry in (load("res://content/presentation/fx_schedules/archer_light.tres") as FxSchedule).entries:
		if entry.preset == &"":
			continue
		used.append(entry.preset)
		var preset := load(FxPreset.path_for(entry.preset)) as FxPreset
		assert_array(preset.validate(picks)).is_empty()
		var start := timeline.contact_frame / float(timeline.fps) + picks.offset_of(entry.at, preset.lead_frames)
		assert_float(start).is_greater_equal(0.0)
		assert_float(start + preset.seconds() - preset.after_seconds).is_less_equal(end_seconds)
	assert_array(used).contains_exactly_in_any_order([&"charge_snap", &"charge_snap", &"release_burst", &"release_burst", &"load_glow", &"after_dots"])


## Blue light on Archer while the energy loads, and on the enemy at both hits.
func test_the_air_lights_blue_on_him_and_then_on_the_enemy() -> void:
	var places: Array[int] = []
	for cue in _timeline().cues:
		if cue.kind == &"light":
			assert_str(String(cue.name)).is_equal("azure")
			places.append(cue.place)
	assert_array(places).contains_exactly_in_any_order([TimelineCue.Place.ACTOR, TimelineCue.Place.TARGET])
