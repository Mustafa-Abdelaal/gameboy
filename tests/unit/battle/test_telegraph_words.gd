extends GdUnitTestSuite
## The line of a boss's warning (BossHud.telegraph_words), with the words of the real data file.


func test_an_attack_on_everyone_names_everyone() -> void:
	var vfx: VfxConfig = load("res://content/presentation/vfx.tres")
	assert_str(BossHud.telegraph_words(vfx, "Boss", "Slam", "")).is_equal("Boss is charging Slam at everyone")


func test_an_attack_on_one_hero_names_the_hero() -> void:
	var vfx: VfxConfig = load("res://content/presentation/vfx.tres")
	assert_str(BossHud.telegraph_words(vfx, "Boss", "Slam", "Welt")).is_equal("Boss is charging Slam at Welt")
