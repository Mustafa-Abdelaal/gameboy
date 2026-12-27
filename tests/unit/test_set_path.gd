extends GdUnitTestSuite
## The lines of a `set` cue (scenery like Alice's storybook), its scenes, and what the validator says about it.

const BOOK: Array[String] = ["-71>-50 unfold", "-50 idle", "-13 cracks", "1>34 shatter"]
const SCENES := "res://content/presentation/stage_sets/"


func _cue(frame: int, cue_name: StringName, lines: Array[String], scope := TimelineCue.Scope.MOVE) -> TimelineCue:
	var cue := TimelineCue.new()
	cue.kind = &"set"
	cue.frame = frame
	cue.scope = scope
	cue.name = cue_name
	cue.path = PackedStringArray(lines)
	return cue


func _timeline(cues: Array[TimelineCue]) -> MoveTimeline:
	var timeline: MoveTimeline = (load("res://content/presentation/timelines/heavy_melee.tres") as MoveTimeline).duplicate(true)
	timeline.cues.append_array(cues)
	return timeline


func _problems(lines: Array[String]) -> String:
	return "\n".join(SetPath.parse(PackedStringArray(lines)).problems)


func test_the_lines_are_read() -> void:
	var path := SetPath.parse(PackedStringArray(BOOK))
	assert_array(Array(path.problems)).is_empty()
	assert_array(path.states).is_equal([&"unfold", &"idle", &"cracks", &"shatter"])
	assert_int(path.line_at(-72.0)).is_equal(-1)
	assert_int(path.line_at(-50.0)).is_equal(1)
	assert_int(path.line_at(34.0)).is_equal(3)
	assert_float(path.share_at(0, -60.5)).is_equal_approx(0.5, 0.001)
	assert_float(path.share_at(1, -13.0)).is_equal(1.0)  # without an end: until the next line
	assert_float(path.share_at(3, 100.0)).is_equal(1.0)


func test_wrong_lines_are_explained() -> void:
	assert_str(_problems([])).contains("does nothing")
	assert_str(_problems(["-71 unfold", "0 idle"])).contains("needs an end")
	assert_str(_problems(["soon unfold"])).contains("must be: frame")
	assert_str(_problems(["5>5 unfold"])).contains("end later")
	assert_str(_problems(["0>20 unfold", "10>30 idle"])).contains("after the line before")


func test_the_timeline_checks_a_set_cue() -> void:
	assert_array(Array(_timeline([_cue(-71, &"storybook", BOOK)]).validate())).is_empty()
	var wrong := "\n".join(_timeline([_cue(-60, &"", BOOK, TimelineCue.Scope.EACH_HIT)]).validate())
	assert_str(wrong).contains("which scenery").contains("again at every hit").contains("first line starts at frame")


func test_the_scenes_have_their_states_and_every_clip_finds_its_parts() -> void:
	var wanted := {"storybook": ["unfold", "idle", "cracks", "shatter", "open", "castle", "works", "whole", "charge", "held", "fall", "press", "tear", "blast"], "pages": ["burst", "snow"],
			"unlimited_blade_works": ["open", "idle", "close"]}
	for file: String in wanted:
		var thing: StageSet = auto_free((load(SCENES + file + ".tscn") as PackedScene).instantiate())
		assert_array(Array(thing.states())).contains_exactly_in_any_order(wanted[file])
		for clip in thing.player().get_animation_list():
			var animation := thing.player().get_animation(clip)
			assert_float(animation.length).is_greater(0.0)
			for track in animation.get_track_count():
				var path := animation.track_get_path(track)
				assert_object(thing.get_node_and_resource(path)[0]).override_failure_message("%s, clip %s: nothing at %s" % [file, clip, path]).is_not_null()
		if "idle" in thing.states():  # keeps its own speed, for as long as the line lasts
			assert_int(thing.player().get_animation(&"idle").loop_mode).is_not_equal(Animation.LOOP_NONE)


## A camera key asks the set for its view; the set turns and stands where the fight is, and its cameras with it.
func test_a_set_brings_its_cameras_and_says_where_its_parts_are() -> void:
	var player: StageSetPlayer = auto_free(StageSetPlayer.new())
	add_child(player)
	assert_object(player.view(&"castle_from")).is_null()
	var now := [-30.0]
	var path := SetPath.parse(PackedStringArray(["-30>-10 charge", "-10>0 fall", "0>20 blast"]))
	player.launch(load(SCENES + "storybook.tscn"), path, func() -> float: return now[0], Vector3(5, 0, 0), Vector3(-3, 0, 0), 4.0, [] as Array[Node])
	for which: String in ["castle", "works", "whole", "charge", "held", "blast"]:
		for end: String in ["from", "to"]:
			assert_object(player.view(StringName("%s_%s" % [which, end]))).override_failure_message(which).is_not_null()
	assert_object(player.view(&"nowhere_from")).is_null()
	var node := player._live[0].node
	var marker: Marker3D = node.get_node("whole_to")
	assert_vector(player.view(&"whole_to").position).is_equal_approx(marker.global_position, Vector3.ONE * 0.001)
	assert_that(player.spot_of(&"Seal")).is_null()  # the seal is not there yet: nobody looks up
	now[0] = -11.0
	player._advance(player._live[0], 0.0)
	assert_float((player.spot_of(&"Seal") as Vector3).y).is_greater(8.0)
	assert_that(player.spot_of(&"Nothing")).is_null()


## Each of the two heroes of the sword wasteland gets his own scene by name: Shirou the shared one in his colours, Archer
## one after his Star Rail ultimate.
func test_each_hero_gets_his_own_sword_wasteland() -> void:
	var made := {}
	for hero: StringName in [&"shirou", &"archer"]:
		var file := StageSet.scene_path(&"unlimited_blade_works", hero)
		assert_str(file).ends_with("%s_unlimited_blade_works.tscn" % hero)
		var works: StageSet = auto_free((load(file) as PackedScene).instantiate())
		add_child(works)
		made[hero] = works
		var states := ["open", "idle", "close", "sky", "field"] if hero == &"archer" else ["open", "idle", "close"]
		assert_array(Array(works.states())).contains_exactly_in_any_order(states)
		for view: String in ["wide", "horizon", "hero"]:
			for end: String in ["from", "to"]:
				assert_object(works.view(StringName("%s_%s" % [view, end]))).override_failure_message(view).is_not_null()
		works.player().play(&"open")
		works.player().seek(works.player().get_animation(&"open").length * 0.5, true)
		assert_float(works.get("opened")).is_equal_approx(0.5, 0.01)
		assert_float((works.get_node("Ground") as GeometryInstance3D).get_instance_shader_parameter(&"opened")).is_equal_approx(0.5, 0.01)
	assert_object(made[&"shirou"]).is_instanceof(BladeWorks)
	assert_float((made[&"shirou"] as BladeWorks).smoke).is_equal(0.0)
	var archer := made[&"archer"] as ArcherBladeWorks
	assert_int(archer.sword_spots.size()).is_greater(500)
	for at in archer.sword_spots:  # none through a fighter's foot
		var from_line := Vector2(at.x, at.z - clampf(at.z, 0.0, archer.hero_metres)).length()
		assert_float(from_line).override_failure_message("a sword at %s" % at).is_greater(3.0)


## Nobody fights with a sword through his foot: the line from the enemies to the hero and the row of enemies stay free, and the
## swords of one kind are one draw call.
func test_no_sword_stands_where_they_fight() -> void:
	var works: Node3D = auto_free((load(SCENES + "unlimited_blade_works.tscn") as PackedScene).instantiate())
	var swords := 0
	for part in works.get_children():
		if not part is MultiMeshInstance3D or not (part.name.ends_with("Near") or part.name.ends_with("Far")):
			continue
		# Without a window Godot keeps no MultiMesh numbers, so they are read from the file: 16 a sword, the place in 3, 7 and 11.
		var file := FileAccess.get_file_as_string((part as MultiMeshInstance3D).multimesh.resource_path)
		var numbers := file.get_slice("buffer = PackedFloat32Array(", 1).split_floats(",")
		swords += numbers.size() / 16
		for i in range(0, numbers.size(), 16):
			var at := Vector3(numbers[i + 3], numbers[i + 7], numbers[i + 11])
			assert_float(Vector2(at.x, at.z - clampf(at.z, 0.0, 11.5)).length()).override_failure_message("%s %d at %s" % [part.name, i / 16, at]).is_greater(3.0)
	assert_int(swords).is_greater(500)


func test_the_validator_knows_missing_scenes_and_wrong_states() -> void:
	var checks := load("res://tools/validate_content.gd")
	var skin := SkinData.new()
	skin.id = &"alice_default"
	var owners := {&"alice_default": [&"alice"]}
	skin.timelines = {&"a": _timeline([_cue(-71, &"storybook", BOOK), _cue(0, &"nobody_made_this", ["0>5 burst"])])}
	ContentValidator.warnings = PackedStringArray()
	assert_array(checks.skin_cue_problems([skin], [], owners)).is_empty()
	assert_str("\n".join(ContentValidator.warnings)).contains("'nobody_made_this' has no scene yet").not_contains("'storybook'")
	skin.timelines = {&"a": _timeline([_cue(-71, &"storybook", ["-71>-50 explode"])])}
	assert_str("\n".join(checks.skin_cue_problems([skin], [], owners))).contains("no state 'explode'").contains("unfold")
	ContentValidator.warnings = PackedStringArray()


## Six points are read as a religious symbol: the seal has five, with a hollow between each two.
func test_the_seal_is_a_star_with_five_points() -> void:
	var reach := []
	reach.resize(10)
	reach.fill(0.0)
	for vertex: Vector3 in (load("res://assets/props/alice/finale_seal_wax.res") as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var sector := posmod(roundi((rad_to_deg(Vector2(vertex.x, vertex.z).angle()) + 90.0) / 36.0), 10)
		reach[sector] = maxf(reach[sector], Vector2(vertex.x, vertex.z).length())
	var points := range(10).filter(func(i: int) -> bool: return reach[i] > 0.45)
	assert_int(points.size()).override_failure_message("reach per 36 degrees: %s" % [reach]).is_equal(5)
	assert_int(points.map(func(i: int) -> int: return i % 2).count(points[0] % 2)).is_equal(5)
