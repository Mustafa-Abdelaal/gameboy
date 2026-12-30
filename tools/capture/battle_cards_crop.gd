extends SceneTree
## Cuts the two "Which battle?" card pictures out of the stills of battle_cards.gd into assets/ui/.
##   tools/godot.sh headless --script res://tools/capture/battle_cards_crop.gd -- --in=/abs/folder

const SIZE := Vector2i(1140, 360)  # twice the picture part of a card, the lean included
## Which still and which part of it, for each picture.
const CUTS := {
	"battle_golden": ["golden_240", Rect2i(330, 205, 1580, 499)],
	"battle_endless": ["endless_240", Rect2i(640, 380, 1140, 360)],
}


func _initialize() -> void:
	var folder := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--in="):
			folder = arg.trim_prefix("--in=")
	for name: String in CUTS:
		var still := Image.load_from_file("%s/%s.png" % [folder, CUTS[name][0]])
		var cut := still.get_region(CUTS[name][1])
		cut.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		cut.save_png("res://assets/ui/%s.png" % name)
	quit()
