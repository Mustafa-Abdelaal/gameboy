class_name PoseCover
extends RefCounted
## The maths of the "effects cover the pose" check (B24), apart from any renderer, so a test can feed it
## made-up pictures. The probe (PoseCoverProbe) takes three pictures of one frozen instant:
##   all   everything on screen
##   base  the same instant with the effects hidden
##   mask  the fighters in white on black
## `measure` says how much of the fighters the effects washed out; `evaluate` judges a run of samples
## against the limits of a PoseCoverConfig.


## Brightness of one pixel, 0 to 1 (Rec. 601 weights).
static func luma(r: int, g: int, b: int) -> float:
	return (0.299 * r + 0.587 * g + 0.114 * b) / 255.0  # standard weights, not gameplay  # tune-ok


## Counts for one instant. The three images must have the same size. Returns:
##   body_pixels    fighter pixels (mask brighter than cfg.mask_cut)
##   washed_pixels  of those, the ones whose brightness changed by more than cfg.washed_threshold
##   share          washed_pixels / body_pixels (0 when no fighter is on screen)
##   effect_pixels  every pixel the effects changed by more than cfg.visible_threshold, on or off the fighters
##   off_body_pixels  of those, the ones off the fighters
##   error          only when the sizes differ
static func measure(all: Image, base: Image, mask: Image, cfg: PoseCoverConfig) -> Dictionary:
	var out := {"body_pixels": 0, "washed_pixels": 0, "share": 0.0, "effect_pixels": 0, "off_body_pixels": 0}
	if all.get_size() != base.get_size() or all.get_size() != mask.get_size():
		out["error"] = "the three pictures differ in size"
		return out
	var a := _rgb(all)
	var b := _rgb(base)
	var m := _rgb(mask)
	var body := 0
	var washed := 0
	var effect := 0
	var off_body := 0
	for i in range(0, a.size() - 2, 3):  # tune-ok
		var delta := absf(luma(a[i], a[i + 1], a[i + 2]) - luma(b[i], b[i + 1], b[i + 2]))  # tune-ok
		var on_body := luma(m[i], m[i + 1], m[i + 2]) > cfg.mask_cut  # tune-ok
		if on_body:
			body += 1
			if delta > cfg.washed_threshold:
				washed += 1
		if delta > cfg.visible_threshold:
			effect += 1
			if not on_body:
				off_body += 1
	out["body_pixels"] = body
	out["washed_pixels"] = washed
	out["share"] = float(washed) / body if body > 0 else 0.0
	out["effect_pixels"] = effect
	out["off_body_pixels"] = off_body
	return out


## The picture's bytes as plain RGB (3 per pixel).
static func _rgb(img: Image) -> PackedByteArray:
	var copy := img
	if img.get_format() != Image.FORMAT_RGB8:
		copy = img.duplicate()
		copy.convert(Image.FORMAT_RGB8)
	return copy.get_data()


## Judges a run of samples. Each sample is a Dictionary with `time` (seconds), `share` and `effect_pixels`
## (as from `measure`). A run of consecutive samples over cfg.max_washed_share is let through when its
## length (samples times `step_seconds`) is at most cfg.flash_grace_seconds. Returns:
##   ok, worst_share, worst_time, max_effect_pixels, problems (sentences, empty when ok)
static func evaluate(samples: Array, step_seconds: float, cfg: PoseCoverConfig) -> Dictionary:
	var worst := 0.0
	var worst_time := 0.0
	var best_effect := 0
	var problems: Array[String] = []
	var run := 0
	var run_start := 0.0
	var run_worst := 0.0
	var runs: Array[Dictionary] = []
	for s in samples:
		var share: float = s["share"]
		if share > worst:
			worst = share
			worst_time = s["time"]
		best_effect = maxi(best_effect, int(s["effect_pixels"]))
		if share > cfg.max_washed_share:
			if run == 0:
				run_start = s["time"]
				run_worst = 0.0
			run += 1
			run_worst = maxf(run_worst, share)
		elif run > 0:
			runs.append({"start": run_start, "count": run, "worst": run_worst})
			run = 0
	if run > 0:
		runs.append({"start": run_start, "count": run, "worst": run_worst})
	for r in runs:
		var length: float = r["count"] * step_seconds
		if length > cfg.flash_grace_seconds + 0.0001:  # float slack on the comparison  # tune-ok
			problems.append("%.0f%% of the fighters washed out at %.2fs, and it stays over the %.0f%% limit for %.2fs (more than the %.2fs a flash may last)" % [
					r["worst"] * 100.0, r["start"], cfg.max_washed_share * 100.0, length, cfg.flash_grace_seconds])  # tune-ok
	if best_effect < cfg.min_effect_pixels:
		problems.append("the effects changed at most %d pixels (needs %d): no effect showed" % [best_effect, cfg.min_effect_pixels])
	return {"ok": problems.is_empty(), "worst_share": worst, "worst_time": worst_time, "max_effect_pixels": best_effect, "problems": problems}
