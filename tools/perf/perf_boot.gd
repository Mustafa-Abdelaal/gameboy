extends Node
## Autoload. Does nothing unless the game is started with `-- --bench-out=<csv>`;
## then it swaps to the bench scene. Works in exported release builds, which refuse
## a scene path on the command line.
func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bench-out="):
			get_tree().change_scene_to_file.call_deferred("res://tools/perf/perf_bench.tscn")
			return
