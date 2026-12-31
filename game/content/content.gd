extends Node
## Autoload `Content`: the game's one ContentRegistry, loaded at startup.
##
##   var sandbox := Content.registry.sandbox()
##   var balance := Content.registry.balance()
##
## Call Content.reload() (e.g. from a debug key) to re-read edited .tres files
## while the game runs; listen to `reloaded` to rebuild anything that holds
## the old resources.
##
## A windowless run (tests, checks, tools) loads the content the first time
## something asks for `registry` instead: all of it takes about 1.8 GB, and many
## of those jobs never look at it. With a window nothing is put off, so that no
## screen stops to load in the middle of the game.

signal reloaded

var registry := ContentRegistry.new():
	get:
		if _load_when_asked:
			_load_when_asked = false  # first: a file that is being loaded may ask for the registry too
			registry.load_all()
		return registry

var _load_when_asked := DisplayServer.get_name() == "headless"


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		registry.load_all()


func reload() -> void:
	registry.reload()
	# These hold a file of content/ for good; kept, they would still name the old objects (the dummy models).
	TeamSelectConfig.forget()
	StatusIcons.forget()
	TeamBannerConfig.forget()
	AttributeIcons.forget()
	UiStyle.forget()
	MenuPlaceConfig.forget()
	CollectionConfig.forget()
	reloaded.emit()
