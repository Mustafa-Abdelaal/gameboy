extends GdUnitTestSuite
## Voice lines have subtitles.


func _audio() -> AudioMap:
	var entry := AudioEntry.new()
	entry.key = &"hero_vo"
	entry.bus = AudioHub.VOICE_BUS
	entry.path = "res://a/first.wav"
	entry.variants = ["res://a/second.wav"]
	var map := AudioMap.new()
	map.sounds = [entry]
	return map


func test_validator_names_a_voice_key_and_file_without_text() -> void:
	var problems := PackedStringArray()
	ContentValidator._check_subtitles([_audio()], problems)
	assert_str("\n".join(problems)).contains("hero_vo")
	var entry := SubtitleEntry.new()
	entry.key = &"hero_vo"
	entry.speaker = "Hero"
	entry.lines = {"first": "Go."}
	var map := SubtitleMap.new()
	map.entries = [entry]
	problems.clear()
	ContentValidator._check_subtitles([_audio(), map], problems)
	assert_str("\n".join(problems)).contains("second.wav")
	entry.lines["second"] = ""  # wordless is allowed
	problems.clear()
	ContentValidator._check_subtitles([_audio(), map], problems)
	assert_array(problems).is_empty()
	assert_str(map.line(&"hero_vo", "res://a/first.wav")).is_equal("Go.")
