extends GdUnitTestSuite
## Stopped time without a battle: how long an effect opens before it hangs, and the data checks.


func _config() -> WorldStopConfig:
	var config := WorldStopConfig.new()
	config.grey_share = 0.9
	config.hang_share = 0.5
	config.hang_after_seconds = 0.1
	return config


func test_an_effect_opens_for_its_share_but_not_longer_than_the_limit() -> void:
	var stop: WorldStop = auto_free(WorldStop.new())
	stop._data = _config()
	assert_float(stop.opens_for(0.1)).is_equal_approx(0.05, 0.0001)
	assert_float(stop.opens_for(3.0)).is_equal_approx(0.1, 0.0001)
	assert_float(stop.opens_for(0.0)).is_equal_approx(0.1, 0.0001)


func test_the_config_is_checked() -> void:
	assert_array(Array(_config().validate())).is_empty()
	var bad := _config()
	bad.grey_share = 1.5
	bad.hang_share = 0.0
	bad.hang_after_seconds = 0.0
	bad.grey_seconds = -1.0
	assert_int(bad.validate().size()).is_equal(4)


func _timeline(cues: Array[TimelineCue]) -> String:
	var tl: MoveTimeline = (load("res://content/presentation/timelines/ultimate_template.tres") as MoveTimeline).duplicate(true)
	tl.cues.append_array(cues)
	return "\n".join(tl.validate())


func _cue(cue_name: StringName, scope: TimelineCue.Scope, frame: int, holds := false) -> TimelineCue:
	var cue := TimelineCue.new()
	cue.kind = &"world_stop"
	cue.name = cue_name
	cue.scope = scope
	cue.frame = frame
	cue.holds_hits = holds
	return cue


func test_a_timeline_needs_both_ends_in_the_right_places() -> void:
	var start := _cue(&"start", TimelineCue.Scope.MOVE, -30, true)
	var end := _cue(&"end", TimelineCue.Scope.LAST_HIT, 10)
	assert_str(_timeline([start, end])).is_empty()
	assert_str(_timeline([start])).contains("runs on 0 times")
	assert_str(_timeline([end])).contains("stops 0 times")
	assert_str(_timeline([start, start, end, end])).contains("stops 2 times")
	assert_str(_timeline([start, _cue(&"end", TimelineCue.Scope.EACH_HIT, 10)])).contains("scope LAST_HIT")
	assert_str(_timeline([start, _cue(&"end", TimelineCue.Scope.LAST_HIT, 10, true)])).contains("holds_hits")
	assert_str(_timeline([_cue(&"pause", TimelineCue.Scope.MOVE, -30)])).contains("not 'pause'")
