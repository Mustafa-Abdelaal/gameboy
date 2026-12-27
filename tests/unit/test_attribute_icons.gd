extends GdUnitTestSuite
## The shared names, colours and pictures of elements, classes and combat types.


func test_every_element_class_and_type_has_a_picture() -> void:
	var icons := AttributeIcons.get_icons()
	assert_array(Array(icons.validate())).is_empty()
	for id: StringName in Attributes.ELEMENTS + Attributes.CLASSES + Attributes.COMBAT_TYPES:
		assert_object(icons.entry(id).icon).override_failure_message("no picture for %s" % id).is_not_null()


func test_a_missing_picture_is_allowed_and_a_missing_entry_is_not() -> void:
	var icons := AttributeIcons.get_icons().duplicate(true) as AttributeIcons
	icons.entries[0].icon = null
	assert_array(Array(icons.validate())).is_empty()
	var gone: AttributeIcon = icons.entries.pop_front()
	assert_str(icons.name_of(gone.id)).is_not_empty()  # the letter still has something to come from
	assert_array(Array(icons.validate())).has_size(1)


func test_a_badge_without_a_picture_draws() -> void:
	var badge: AttributeBadge = auto_free(AttributeBadge.make(&"no_such_thing", 26.0))
	add_child(badge)
	await get_tree().process_frame
	assert_vector(badge.size).is_equal(Vector2.ONE * 26.0)
