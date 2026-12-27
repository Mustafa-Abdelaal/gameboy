extends GdUnitTestSuite
## The boss's voice and sounds: every key his skin names is real, his lines at moments reach the voice
## player, and a hero's skin is left to the VoiceDirector.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const BattleScript := preload("res://game/battle/battle.gd")
const SKIN := "res://content/skins/flame_reaver_default.tres"
const AUDIO := "res://content/audio/audio.tres"


func _hub() -> AudioHub:
	var hub := AudioHub.get_hub(get_tree())
	await get_tree().process_frame
	return hub


func _speaker(party: bool) -> Combatant:
	var unit := Combatant.from_character(F.hero(&"a"), 0) if party else Combatant.from_enemy(load("res://content/enemies/flame_reaver.tres"), 0, 0)
	unit.skin = load(SKIN)
	return unit


func test_every_sound_the_boss_names_exists() -> void:
	var skin: SkinData = load(SKIN)
	var map: AudioMap = load(AUDIO)
	var keys: Array = [skin.hurt_sound, skin.hurt_heavy_sound, skin.defeat_sound, skin.appear_fx.sound]
	for table: Dictionary in [skin.move_swing_sounds, skin.move_hit_sounds, skin.move_voice_sounds, skin.moment_voice_sounds]:
		keys.append_array(table.values())
	for key: StringName in keys:
		assert_object(map.entry(key)).override_failure_message("no sound %s" % key).is_not_null()
	for moment: StringName in VoiceRules.FOE_MOMENTS:
		assert_bool(skin.moment_voice_sounds.has(moment)).is_true()


func test_the_boss_speaks_at_his_moments() -> void:
	var hub := await _hub()
	var battle: Node = auto_free(BattleScript.new())
	battle._hub = hub
	var boss := _speaker(false)
	for moment: StringName in VoiceRules.FOE_MOMENTS:
		battle._foe_line(boss, moment)
		assert_str(String(hub.voice_key())).is_equal(String(boss.skin.moment_voice_sounds[moment]))


func test_a_hero_is_not_spoken_for() -> void:
	var hub := await _hub()
	var battle: Node = auto_free(BattleScript.new())
	battle._hub = hub
	var before := hub.play_count
	battle._foe_line(_speaker(true), &"entrance")
	assert_int(hub.play_count).is_equal(before)


func test_the_defeat_sound_brings_his_last_words() -> void:
	var hub := await _hub()
	hub.play_sfx(&"fr_die")
	assert_str(String(hub.voice_key())).is_equal("fr_vo_die")
