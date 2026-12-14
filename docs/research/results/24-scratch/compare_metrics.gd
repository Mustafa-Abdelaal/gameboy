# Godot's own image compare (scratch tool from result 24). Run from any small project:
#   godot --headless --path <dir> -s compare_metrics.gd -- golden.png new.png
# Prints Image.compute_image_metrics: max, mean, root mean squared, peak SNR.
extends SceneTree


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var golden := Image.load_from_file(args[0])
	var other := Image.load_from_file(args[1])
	var m := golden.compute_image_metrics(other, false)
	print("max=%d mean=%.3f rms=%.3f psnr=%.2f" % [m["max"], m["mean"], m["root_mean_squared"], m["peak_snr"]])
	quit(0 if m["max"] == 0 else 1)
