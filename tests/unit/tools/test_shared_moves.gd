extends GdUnitTestSuite
## The shared move library (P19): the catalog and the sets load and validate, a broken catalog is caught,
## the filters and the set spec work. Data and rules only; importing a clip is not tested here.

const CATALOG := "res://content/shared_moves/catalog.tres"
const SETS := "res://content/shared_moves/sets.tres"
const DIR := "res://content/body_profiles/"


func _catalog() -> SharedMoveCatalog:
	return load(CATALOG) as SharedMoveCatalog


func _sets() -> SharedMoveSets:
	return load(SETS) as SharedMoveSets


func _types() -> BodyTypes:
	return load(DIR + "body_types.tres") as BodyTypes


func _profiles() -> Array[Resource]:
	var out: Array[Resource] = []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".tres") and f != "body_types.tres" and f != "clip_suits.tres":
			out.append(load(DIR + f))
	return out


func _mv(id: String, moment := "idle", source := "welt/Ani_StandBy") -> SharedMove:
	var m := SharedMove.new()
	m.id = StringName(id)
	m.display_name = id
	m.moment = StringName(moment)
	m.weapon = &"none"
	m.source = source
	m.source_body = &"standard"
	m.body_types = PackedStringArray(["standard"])
	return m


func _cat_of(list: Array[SharedMove]) -> SharedMoveCatalog:
	var c := _catalog().duplicate() as SharedMoveCatalog
	c.moves = list
	return c


func test_shipped_catalog_is_valid() -> void:
	var c := _catalog()
	assert_object(c).is_not_null()
	assert_int(c.moves.size()).is_greater(20)
	assert_array(c.validate(_types(), _profiles())).is_empty()


func test_shipped_sets_are_valid_and_complete() -> void:
	var s := _sets()
	var c := _catalog()
	assert_array(s.validate(c)).is_empty()
	for want: String in ["sword_basic", "unarmed_basic"]:
		var set := s.find(StringName(want))
		assert_object(set).override_failure_message(want).is_not_null()
		for moment: String in ["idle", "basic", "light", "heavy", "light_hit", "heavy_hit", "stagger_start", "stagger_loop", "stagger_recover", "victory"]:
			assert_bool(set.entries.has(StringName(moment))).override_failure_message("%s lacks %s" % [want, moment]).is_true()


func test_every_hero_source_is_in_its_library() -> void:
	# the check that a catalog entry points at a clip that exists is part of validate(); break one and it must say so
	var bad := _mv("x_missing", "idle", "welt/Ani_DoesNotExist")
	var problems := _cat_of([bad]).validate(_types(), _profiles())
	assert_bool(problems.any(func(p: String) -> bool: return p.contains("has no clip called Ani_DoesNotExist"))).is_true()


func test_unknown_moment_weapon_and_body_type_are_caught() -> void:
	var bad := _mv("x_bad", "dance")
	bad.weapon = &"laser"
	bad.body_types = PackedStringArray(["standard", "giant"])
	var text := "\n".join(PackedStringArray(_cat_of([bad]).validate(_types(), _profiles())))
	assert_str(text).contains("unknown moment \"dance\"")
	assert_str(text).contains("unknown weapon kind \"laser\"")
	assert_str(text).contains("body type \"giant\"")


func test_duplicates_are_caught() -> void:
	var a := _mv("same")
	var b := _mv("same", "idle", "welt/Ani_StandBy")
	var text := "\n".join(PackedStringArray(_cat_of([a, b]).validate(_types(), _profiles())))
	assert_str(text).contains("the id appears twice")
	assert_str(text).contains("the same clip welt/Ani_StandBy")


func test_source_body_must_match_the_profile() -> void:
	var m := _mv("x_body")
	m.source_body = &"slim"
	m.body_types = PackedStringArray(["slim"])
	var text := "\n".join(PackedStringArray(_cat_of([m]).validate(_types(), _profiles())))
	assert_str(text).contains("body profile of welt says standard")


func test_filter_by_moment_weapon_and_body() -> void:
	var c := _catalog()
	for m in c.filter(&"heavy_hit"):
		assert_str(String(m.moment)).is_equal("heavy_hit")
	var swords := c.filter(&"basic", &"two_handed_sword")
	assert_bool(swords.any(func(m: SharedMove) -> bool: return m.id == &"saber_basic")).is_true()
	assert_bool(swords.any(func(m: SharedMove) -> bool: return m.id == &"welt_basic")).is_false()
	var slim := c.filter(&"idle", &"", &"slim")
	assert_bool(slim.any(func(m: SharedMove) -> bool: return m.id == &"saber_idle")).is_true()
	assert_bool(slim.any(func(m: SharedMove) -> bool: return m.id == &"welt_idle")).is_false()
	# a hit with no weapon still shows when a weapon is chosen
	assert_bool(c.filter(&"light_hit", &"two_handed_sword").is_empty()).is_false()
	assert_bool(c.filter(&"light_hit", &"two_handed_sword", &"", false).is_empty()).is_true()


func test_spec_resolves_sets_and_overrides() -> void:
	var s := _sets()
	var c := _catalog()
	var r := s.resolve("sword_basic,heavy=welt_heavy", c)
	assert_bool(r.has("error")).is_false()
	assert_str(String(r[&"heavy"])).is_equal("welt_heavy")
	assert_str(String(r[&"basic"])).is_equal("saber_basic")
	assert_bool(s.resolve("nope", c).has("error")).is_true()
	assert_bool(s.resolve("idle=welt_heavy", c).has("error")).is_true()  # fills another moment
	assert_bool(s.resolve("dance=welt_idle", c).has("error")).is_true()
	assert_bool(s.resolve("idle=nothing", c).has("error")).is_true()


func test_set_with_a_wrong_moment_is_caught() -> void:
	var set := SharedMoveSet.new()
	set.id = &"broken"
	set.entries = {&"idle": &"saber_basic", &"basic": &"no_such_move"}
	var sets := SharedMoveSets.new()
	sets.id = &"t"
	sets.sets = [set]
	var text := "\n".join(PackedStringArray(sets.validate(_catalog())))
	assert_str(text).contains("which fills the moment basic")
	assert_str(text).contains("which the catalog does not have")
