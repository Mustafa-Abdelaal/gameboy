extends GdUnitTestSuite
## The words for support effects (SupportText.effect_words).


func _damage(scale: HealEffect.ScaleWith) -> DamageEffect:
	var effect := DamageEffect.new()
	effect.multiplier = 1.5  # tune-ok
	effect.scale_with = scale
	return effect


func _heal(scale: HealEffect.ScaleWith) -> HealEffect:
	var effect := HealEffect.new()
	effect.multiplier = 0.3  # tune-ok
	effect.scale_with = scale
	return effect


func _shield(scale: HealEffect.ScaleWith) -> ShieldEffect:
	var effect := ShieldEffect.new()
	effect.scale_with = scale
	return effect


func test_words_name_the_stat_damage_grows_from() -> void:
	assert_str(SupportText.effect_words(_damage(HealEffect.ScaleWith.CASTER_MAX_HP))).is_equal("damage x1.5 of own health")
	assert_str(SupportText.effect_words(_damage(HealEffect.ScaleWith.CASTER_DEFENSE))).is_equal("damage x1.5 of defense")


func test_words_name_the_stat_a_heal_grows_from() -> void:
	assert_str(SupportText.effect_words(_heal(HealEffect.ScaleWith.TARGET_MAX_HP))).is_equal("heals 30% of the target's health")
	assert_str(SupportText.effect_words(_heal(HealEffect.ScaleWith.CASTER_MAX_HP))).is_equal("heals 30% of own health")
	assert_str(SupportText.effect_words(_heal(HealEffect.ScaleWith.CASTER_DEFENSE))).is_equal("heals 30% of defense")


func test_words_name_the_stat_a_shield_grows_from() -> void:
	assert_str(SupportText.effect_words(_shield(HealEffect.ScaleWith.TARGET_MAX_HP))).is_equal("shield of the target's health")
	assert_str(SupportText.effect_words(_shield(HealEffect.ScaleWith.CASTER_DEFENSE))).is_equal("shield of defense")


func test_words_from_attack_are_unchanged() -> void:
	assert_str(SupportText.effect_words(_damage(HealEffect.ScaleWith.CASTER_ATTACK))).is_equal("damage x1.5")
	assert_str(SupportText.effect_words(_heal(HealEffect.ScaleWith.CASTER_ATTACK))).is_equal("heals 30%")
	assert_str(SupportText.effect_words(_shield(HealEffect.ScaleWith.CASTER_ATTACK))).is_equal("shield")
