extends Node
## Autoload `Content`: the game's one ContentRegistry, loaded at startup.
##
##   var sandbox := Content.registry.sandbox()
##   var balance := Content.registry.balance()
##
## Call Content.reload() (e.g. from a debug key) to re-read edited .tres files
## while the game runs; listen to `reloaded` to rebuild anything that holds
## the old resources.

signal reloaded

var registry := ContentRegistry.new()


func _ready() -> void:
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
