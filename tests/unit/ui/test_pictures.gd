extends GdUnitTestSuite
## The small pictures of heroes and enemies: every real enemy has a face, and the picture maker shows the
## standing pose, never the pose a model is built in (arms straight out).


func test_every_real_enemy_has_a_face_for_the_turn_order() -> void:
	var without := PackedStringArray()
	for enemy: EnemyData in Content.registry.all_of(&"EnemyData"):
		if str(enemy.skin.anim_idle).begins_with("imported/") and enemy.skin.portrait == null:  # its own model and clips
			without.append(str(enemy.id))
	assert_str(", ".join(without)).is_empty()


func test_the_picture_maker_puts_a_model_in_its_standing_pose() -> void:
	var skin: SkinData = Content.registry.character(&"sonic").default_skin
	var stage: PreviewStage = auto_free(PreviewStage.new())
	add_child(stage)
	assert_bool(stage.setup(skin, true, false)).is_true()
	assert_bool(stage.has_pose).is_true()
	var player := stage.find_child("AnimationPlayer", true, false) as AnimationPlayer
	assert_str(player.current_animation).is_equal(str(skin.worn().anim_idle))


func test_a_weapon_that_is_no_sword_is_not_called_one() -> void:
	var welt := Content.registry.character(&"welt")
	var cane: WeaponData = GalleryLogic.signature_weapon(&"welt")
	assert_str(WeaponText.kind(cane)).is_equal("Cane")
	assert_str(WeaponText.hero_kind(welt)).is_equal("Cane")
	assert_str(str(cane.weapon_class)).is_equal(str(welt.weapon_class))  # who can use it did not change
	assert_str(WeaponText.hero_kind(Content.registry.character(&"saber"))).is_equal("Sword")


## Playable = what the team pick screen lists: every hero with a body and moves.
func test_every_playable_hero_has_a_portrait_on_the_default_skin() -> void:
	var heroes: Array[CharacterData] = []
	for hero: CharacterData in Content.registry.all_of(&"CharacterData"):
		heroes.append(hero)
	var playable := RosterGrid.offered(heroes)
	assert_array(playable).is_not_empty()
	var without := PackedStringArray()
	for hero in playable:
		if hero.default_skin == null or hero.default_skin.worn().portrait == null:
			without.append(str(hero.id))
	assert_str(", ".join(without)).is_empty()
