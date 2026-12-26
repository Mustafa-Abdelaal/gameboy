extends GdUnitTestSuite
## Body profiles (P17): the measured skeleton files, the body-type thresholds and the clip marks.
## Data and rules only; measuring a model is not tested here.

const DIR := "res://content/body_profiles/"
const EXPECTED := {
	"sonic": &"small",
	"gintoki": &"broad",
	"welt": &"standard", "archer": &"standard", "mydei": &"standard", "kenshiro": &"standard",
	"aml_minion02": &"standard", "aml_minion03": &"standard",
	"saber": &"slim", "kiana": &"slim", "raiden_mei": &"slim",
	"raiden_shogun": &"slim", "lasignora": &"slim", "alice": &"slim",
}


func _types() -> BodyTypes:
	return load(DIR + "body_types.tres") as BodyTypes


func test_profile_loads_with_positive_lengths() -> void:
	var p := load(DIR + "welt.tres") as BodyProfile
	assert_object(p).is_not_null()
	assert_str(String(p.id)).is_equal("welt")
	assert_float(p.hips_height).is_greater(0.0)
	assert_float(p.arm_length).is_greater(0.0)
	assert_float(p.shoulder_width).is_greater(0.0)
	assert_array(p.validate()).is_empty()


func test_thresholds_classify_known_characters() -> void:
	var types := _types()
	assert_array(types.validate()).is_empty()
	for id: String in EXPECTED:
		var p := load(DIR + id + ".tres") as BodyProfile
		assert_object(p).override_failure_message("no profile for " + id).is_not_null()
		assert_str(String(types.classify(p))).override_failure_message(id).is_equal(String(EXPECTED[id]))
		assert_str(String(p.body_type)).override_failure_message(id + " stored type").is_equal(String(EXPECTED[id]))


func test_negative_length_is_caught() -> void:
	var p := (load(DIR + "welt.tres") as BodyProfile).duplicate() as BodyProfile
	p.arm_length = -0.4
	var problems := p.validate()
	assert_int(problems.size()).is_greater(0)
	assert_str(problems[0]).contains("arm_length")
	var all := BodyTypes.check_all([_types()], [p], [])
	assert_int(all.size()).is_greater(0)


func test_stale_type_is_caught() -> void:
	var p := (load(DIR + "sonic.tres") as BodyProfile).duplicate() as BodyProfile
	p.body_type = &"broad"
	var all := BodyTypes.check_all([_types()], [p], [])
	assert_int(all.size()).is_equal(1)


func test_clip_suits_defaults_to_source_type_and_checks_marks() -> void:
	var welt := load(DIR + "welt.tres") as BodyProfile
	var suits := ClipSuits.new()
	suits.id = &"test"
	assert_array(Array(suits.suits("welt/Welt_heavy", welt))).contains_exactly(["standard"])
	suits.marks["welt/Welt_heavy"] = PackedStringArray(["standard", "broad"])
	assert_array(Array(suits.suits("welt/Welt_heavy", welt))).contains_exactly(["standard", "broad"])
	assert_array(suits.validate(_types(), [&"welt"])).is_empty()
	suits.marks["welt/Welt_basic"] = PackedStringArray(["giant"])
	assert_int(suits.validate(_types(), [&"welt"]).size()).is_greater(0)
