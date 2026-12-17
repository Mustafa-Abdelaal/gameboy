class_name PoseCoverConfig
extends Resource
## The numbers of the "effects cover the pose" check (B24), file content/presentation/pose_cover.tres.
## The check freezes one instant of a move, takes a picture with everything, one without the effects and
## one that marks the fighters, and counts how many fighter pixels the effects washed out
## (tools/check_pose_cover.sh; the maths is in PoseCover). Look only: nothing here touches gameplay.

@export var id: StringName
## A fighter pixel counts as washed out when its brightness (0 to 1) changed by more than this
## between the picture with effects and the one without.
@export_range(0.0, 1.0) var washed_threshold: float = 0.35  # tune-ok
## A pixel outside the fighters counts as an effect pixel when its brightness changed by more than this.
@export_range(0.0, 1.0) var visible_threshold: float = 0.1  # tune-ok
## The mask picture marks fighters in white; a pixel brighter than this is a fighter pixel.
@export_range(0.0, 1.0) var mask_cut: float = 0.5  # tune-ok
## The most a sample may wash out (share of fighter pixels, 0 to 1). A starting guess from the research
## (result 05): tune it by eye.
@export_range(0.0, 1.0) var max_washed_share: float = 0.3  # tune-ok
## A run of samples over the limit is let through when it lasts no longer than this (a flash), in seconds.
@export var flash_grace_seconds: float = 0.1  # tune-ok
## The effects must change at least this many pixels in the best sample, or the check says the effect
## never showed (so a run where nothing played cannot pass by accident).
@export var min_effect_pixels: int = 200  # tune-ok
## Sampling: from the moment the move starts, one sample every `step_frames` game frames (30 per
## second in the capture), for `window_frames` frames.
@export var step_frames: int = 3  # tune-ok
@export var window_frames: int = 90  # tune-ok
## The pictures are shrunk to this width before counting (the height follows), to keep the counting fast.
@export var analysis_width: int = 640  # tune-ok
## Game frames per second of the capture run, to turn frames into seconds (match `--fixed-fps`).
@export var fps: int = 30  # tune-ok


func validate() -> Array[String]:
	var out: Array[String] = []
	if max_washed_share <= 0.0 or max_washed_share >= 1.0:
		out.append("pose cover %s: max_washed_share must be between 0 and 1" % id)
	if washed_threshold <= 0.0:
		out.append("pose cover %s: washed_threshold must be above 0" % id)
	if step_frames < 1 or window_frames < step_frames:
		out.append("pose cover %s: step_frames must be 1 or more and window_frames at least step_frames" % id)
	if analysis_width < 16 or fps < 1:  # tune-ok
		out.append("pose cover %s: analysis_width must be 16 or more and fps 1 or more" % id)
	if flash_grace_seconds < 0.0 or min_effect_pixels < 0:
		out.append("pose cover %s: flash_grace_seconds and min_effect_pixels cannot be negative" % id)
	return out
