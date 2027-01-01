extends GdUnitTestSuite
## Two content files of one kind must not share an id: ContentRegistry would keep the second and drop the first
## without a word. Reads the .tres text, so nothing gets loaded and the registry cannot hide the clash.


func test_no_two_content_files_share_an_id() -> void:
	var seen := {}
	var clashes := _clashes(ContentRegistry.list_files(ContentRegistry.DEFAULT_ROOT), seen)
	assert_int(seen.size()).override_failure_message("no id was read from content/").is_greater(0)
	assert_array(Array(clashes)).is_empty()


func test_a_shared_id_is_found() -> void:
	var text := '[gd_resource type="Resource" script_class="Thing" format=3]\n\n[resource]\nid = &"twin"\n'
	var paths := PackedStringArray([create_temp_dir("ids") + "/a.tres", create_temp_dir("ids") + "/b.tres"])
	for path in paths:
		FileAccess.open(path, FileAccess.WRITE).store_string(text)
	assert_int(_clashes(paths, {}).size()).is_equal(1)


## One line for every file whose kind and id an earlier file already has. `seen` fills with "kind id" -> path.
func _clashes(paths: PackedStringArray, seen: Dictionary) -> PackedStringArray:
	var kind_words := RegEx.create_from_string(' script_class="(\\w+)"| type="(\\w+)"')
	var id_line := RegEx.create_from_string('(?m)^id = &?"([^"]+)"')
	var out := PackedStringArray()
	for path in paths:
		var text := FileAccess.get_file_as_string(path)
		var found := id_line.search(text, maxi(text.rfind("\n[resource]"), 0))
		if found == null:
			continue
		var kind := kind_words.search_all(text.get_slice("\n", 0))[-1]
		var key := "%s%s '%s'" % [kind.get_string(1), kind.get_string(2), found.get_string(1)]
		if seen.has(key):
			out.append("%s is in both %s and %s" % [key, seen[key], path])
		else:
			seen[key] = path
	return out
