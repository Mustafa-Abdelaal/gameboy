extends SceneTree
## Content validation: loads every resource under res://content and checks it
## with ContentValidator (game/content/content_validator.gd). Prints one line
## per problem and exits 1 if there are any.
## Run through tools/verify.sh, or:
##   tools/godot.sh headless --script res://tools/validate_content.gd


func _initialize() -> void:
	var registry := ContentRegistry.new()
	registry.load_all(ResourceLoader.CACHE_MODE_IGNORE)
	var problems := ContentValidator.validate(registry.all_resources())
	for path in registry.failed_paths:
		problems.append("could not load %s" % path)
	for p in problems:
		printerr("validate_content: PROBLEM: %s" % p)
	print("validate_content: %d files checked, %d problems" % [
		registry.all_resources().size() + registry.failed_paths.size(), problems.size()])
	quit(1 if problems.size() > 0 else 0)
