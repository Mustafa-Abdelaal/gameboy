extends "res://tests/integration/cue_battle_suite.gd"
## Heroes who fight through a second model, in the real battle scene: a creature that comes for one move.
## The models are stand-ins from game/dev.

const PROPS := "res://game/dev/props"
const CREATURE := &"stand_in_creature"
const COMES: Array[String] = ["-20 appear beside_hero 1 clip Ani_Skill02_Ready", "-8 hover front_of_target 1 clip Ani_Skill02 hit 40",
		"16>26 fade front_of_target 1"]


func _lines(kind: StringName, lines: Array[String], cue_name := &"") -> TimelineCue:
	var cue := _cue(kind, int(float(lines[0].get_slice(" ", 0))), TimelineCue.Scope.MOVE, cue_name)
	cue.path = PackedStringArray(lines)
	return cue


func test_a_creature_comes_plays_its_clips_and_is_gone_after_the_move(timeout := 600000) -> void:
	var battle := _battle("heavy", [_lines(&"prop", COMES, CREATURE)])
	battle._cues.prop_dir = PROPS
	var clips := {}
	var over := _fire(battle)
	var seen := {"solid": false, "floor": 0.0}
	await _until(func() -> bool:
		for p: PropPlayer.Prop in battle._cues.prop_player._live:
			var body := (p.own as CreatureProp).body
			if p.line >= 0 and body != null:
				clips[body.anim.current_animation.get_slice("/", 1)] = true
				seen.solid = seen.solid or body.gone <= 0.0
				seen.floor = maxf(seen.floor, absf(p.node.global_position.y - _hero(battle).home_position.y))
		return not over.is_empty())
	assert_array(clips.keys()).contains(["Ani_Skill02_Ready", "Ani_Skill02"])
	assert_bool(seen.solid).is_true()
	assert_float(seen.floor).is_less(HOME)
	assert_array(battle._cues.prop_player._live).is_empty()
	_check_settled(battle)
