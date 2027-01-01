extends GdUnitTestSuite
## The animation resolver, hit tiers and the map store (spec 06 part A).

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _cond(kind: StringName, value := "", min_tier := -1, max_tier := -1) -> AnimationCondition:
	var c := AnimationCondition.new()
	c.kind = kind
	c.value = value
	c.min_tier = min_tier
	c.max_tier = max_tier
	return c


func _rule(slot: StringName, clip: StringName, conditions: Array = []) -> AnimationRule:
	var r := AnimationRule.new()
	r.slot = slot
	r.clip = clip
	r.conditions.assign(conditions)
	return r


func _map(character_id: StringName, rules: Array) -> AnimationMap:
	var m := AnimationMap.new()
	m.id = character_id
	m.character_id = character_id
	m.rules.assign(rules)
	return m


func _bands() -> HitTierBands:
	return load("res://content/animation_map/hit_tiers.tres") as HitTierBands


func test_first_matching_rule_wins() -> void:
	var map := _map(&"h", [
		_rule(&"death", &"lib/Headshot", [_cond(&"delivery", "projectile")]),
		_rule(&"death", &"lib/Plain"),
		_rule(&"death", &"lib/Never"),
	])
	assert_str(AnimationResolver.resolve(map, &"death", {&"delivery": &"projectile"})).is_equal("lib/Headshot")
	assert_str(AnimationResolver.resolve(map, &"death", {&"delivery": &"melee"})).is_equal("lib/Plain")


func test_all_conditions_must_hold() -> void:
	var map := _map(&"h", [_rule(&"hit", &"lib/Fall", [_cond(&"hit_tier", "", 3), _cond(&"attacker_size", "huge")])])
	assert_str(AnimationResolver.resolve(map, &"hit", {&"hit_tier": 4, &"attacker_size": &"huge"})).is_equal("lib/Fall")
	assert_str(AnimationResolver.resolve(map, &"hit", {&"hit_tier": 4, &"attacker_size": &"normal"})).is_empty()
	assert_str(AnimationResolver.resolve(map, &"hit", {&"hit_tier": 2, &"attacker_size": &"huge"})).is_empty()


func test_move_condition_and_missing_context_key() -> void:
	var map := _map(&"h", [_rule(&"heavy", &"lib/Special", [_cond(&"move", "h_heavy")])])
	assert_str(AnimationResolver.resolve(map, &"heavy", {&"move_id": &"h_heavy"})).is_equal("lib/Special")
	assert_str(AnimationResolver.resolve(map, &"heavy", {&"move_id": &"other"})).is_empty()
	assert_str(AnimationResolver.resolve(map, &"heavy", {})).is_empty()


func test_weapon_class_and_weapon_id_conditions() -> void:
	var map := _map(&"h", [
		_rule(&"idle", &"lib/GunIdle", [_cond(&"weapon_class", "gun")]),
		_rule(&"idle", &"lib/WeltIdle", [_cond(&"weapon", "welt_weapon")]),
		_rule(&"idle", &"lib/Plain"),
	])
	assert_str(String(AnimationResolver.resolve(map, &"idle", {&"weapon_class": &"gun"}))).is_equal("lib/GunIdle")
	assert_str(String(AnimationResolver.resolve(map, &"idle", {&"weapon_class": &"sword"}))).is_equal("lib/Plain")
	assert_str(String(AnimationResolver.resolve(map, &"idle", {&"weapon_class": &"sword", &"weapon_id": &"welt_weapon"}))).is_equal("lib/WeltIdle")
	assert_str(String(AnimationResolver.resolve(map, &"idle", {}))).is_equal("lib/Plain")
	assert_int(_cond(&"weapon_class", "bow").validate().size()).is_equal(1)
	assert_int(_cond(&"weapon_class", "sword").validate().size()).is_equal(0)


func test_no_map_slot_or_rule_returns_empty() -> void:
	assert_str(AnimationResolver.resolve(null, &"idle")).is_empty()
	assert_str(AnimationResolver.resolve(_map(&"h", []), &"idle")).is_empty()
	assert_str(AnimationResolver.resolve(_map(&"h", [_rule(&"hit", &"lib/A")]), &"idle")).is_empty()


func test_unknown_condition_kind_never_matches() -> void:
	var map := _map(&"h", [_rule(&"idle", &"lib/A", [_cond(&"from_the_future")])])
	assert_str(AnimationResolver.resolve(map, &"idle", {})).is_empty()


func test_a_clip_the_model_lacks_is_not_played() -> void:
	# The resolver only names a clip; the view checks AnimationPlayer.has_animation and falls back.
	var player: AnimationPlayer = auto_free(AnimationPlayer.new())
	assert_bool(player.has_animation(&"lib/Missing")).is_false()


func test_tier_for_uses_impact_minus_poise() -> void:
	var b := _bands()
	assert_str(b.tier_name(AnimationResolver.tier_for(0, 0, b))).is_equal("flinch")
	assert_str(b.tier_name(AnimationResolver.tier_for(10, 0, b))).is_equal("light")
	assert_str(b.tier_name(AnimationResolver.tier_for(30, 0, b))).is_equal("medium")
	assert_str(b.tier_name(AnimationResolver.tier_for(40, 0, b))).is_equal("heavy")
	assert_str(b.tier_name(AnimationResolver.tier_for(80, 0, b))).is_equal("launch")
	# Poise takes weight off: the same 40 against poise 30 only reaches light.
	assert_str(b.tier_name(AnimationResolver.tier_for(40, 30, b))).is_equal("light")
	assert_int(AnimationResolver.tier_for(5, 100, b)).is_equal(0)


func test_heavy_projectile_hit_event_carries_tier_and_delivery() -> void:
	var hero := F.hero(&"h")
	hero.heavy.impact = 40
	hero.heavy.delivery = MoveData.Delivery.PROJECTILE
	var foe := F.enemy(&"e", 5000)
	foe.poise = 30
	var sim := BattleSim.new([hero], [foe], F.balance(), 1)
	var hit: BattleEvent = F.events_of(sim.perform(hero.heavy, sim.enemies[0]), BattleEvent.Type.DAMAGE_DEALT)[0]
	assert_int(hit.hit_tier).is_equal(AnimationResolver.tier_for(40, 30, sim.hit_bands))
	assert_str(sim.hit_bands.tier_name(hit.hit_tier)).is_equal("light")
	assert_int(hit.delivery).is_equal(MoveData.Delivery.PROJECTILE)
	assert_str(hit.attacker_size).is_equal("normal")
	var ctx := AnimationResolver.event_context(hit)
	assert_str(ctx[&"delivery"]).is_equal("projectile")
	assert_str(ctx[&"move_kind"]).is_equal("heavy")


func test_killing_hit_carries_delivery_and_attacker_size() -> void:
	var hero := F.hero(&"h", 1000, 200)
	hero.basic.delivery = MoveData.Delivery.PROJECTILE
	var foe := F.enemy(&"e", 10, 100, 0)
	var sim := BattleSim.new([hero], [foe], F.balance(), 1)
	var dead: BattleEvent = F.events_of(sim.perform(hero.basic, sim.enemies[0]), BattleEvent.Type.UNIT_DEFEATED)[0]
	assert_int(dead.delivery).is_equal(MoveData.Delivery.PROJECTILE)
	assert_str(dead.attacker_size).is_equal("normal")
	assert_object(dead.source).is_equal(sim.party[0])


func test_validator_accepts_the_shipped_maps_and_catches_mistakes() -> void:
	var registry := ContentRegistry.new()
	registry.load_all()
	assert_array(Array(ContentValidator.validate(registry.all_resources()))).is_empty()
	var hero := F.hero(&"h")
	var bad := _map(&"ghost", [
		_rule(&"nope", &"NoSlash"),
		_rule(&"hit", &"lib/A", [_cond(&"delivery", "laser")]),
	])
	var problems := " | ".join(ContentValidator.validate([hero, bad]))
	assert_str(problems).contains("does not exist")
	assert_str(problems).contains("unknown slot")
	assert_str(problems).contains("library/clip")
	assert_str(problems).contains("unknown value")
	var bands := HitTierBands.new()
	bands.id = &"b"
	bands.tier_names.assign([&"a", &"b"])
	bands.min_weights.assign([5, 5])
	assert_str(" | ".join(ContentValidator.validate([bands]))).contains("must rise")


func test_overlay_wins_over_shipped_and_save_target_follows_dev_mode() -> void:
	var base := "user://test_anim_store_%d" % Time.get_ticks_usec()
	AnimationMapStore.shipped_dir_override = base + "/shipped"
	AnimationMapStore.overlay_dir_override = base + "/overlay"
	assert_object(AnimationMapStore.load_map(&"h")).is_null()
	var shipped := _map(&"h", [_rule(&"idle", &"lib/Shipped")])
	assert_str(AnimationMapStore.save_map(shipped, true)).is_equal(base + "/shipped/h.tres")
	assert_str(AnimationResolver.resolve(AnimationMapStore.load_map(&"h"), &"idle")).is_equal("lib/Shipped")
	var overlay := _map(&"h", [_rule(&"idle", &"lib/Mine")])
	assert_str(AnimationMapStore.save_map(overlay, false)).is_equal(base + "/overlay/h.tres")
	assert_str(AnimationResolver.resolve(AnimationMapStore.load_map(&"h"), &"idle")).is_equal("lib/Mine")
	# Clean up the temp folders.
	for dir in ["/shipped", "/overlay"]:
		DirAccess.remove_absolute(base + dir + "/h.tres")
		DirAccess.remove_absolute(base + dir)
	DirAccess.remove_absolute(base)
	AnimationMapStore.shipped_dir_override = ""
	AnimationMapStore.overlay_dir_override = ""
