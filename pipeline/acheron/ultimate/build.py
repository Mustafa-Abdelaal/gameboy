"""Writes Acheron's ultimate: its timeline and its camera move. Run from the project folder: python3 pipeline/acheron/ultimate/build.py
Times are seconds into the joined clip Ani_Skill03. Her four cuts land at 1.98, 2.42, 3.10 and 3.55 (tools/anim/detect_hits.sh). Two hits now:
the last two cuts. If her kit gets four hits: HIT_1 = 2.05 and GAP = 0.5 keeps each number within 0.13 s of its cut."""
FPS = 60
HIT_1, GAP = 3.1, 0.45
HIT_2 = HIT_1 + GAP
BURST, BAND_OUT, CUTS, SHEATHE, HOME = 0.5, 1.2, 1.9, 4.9, 6.0
OUT = "content/presentation/"


def cue(name, at, kind, scope=0, /, **more):
	base = {0: HIT_1, 1: None, 2: HIT_2, 3: HIT_1}[scope]
	frame = 0 if at is None else round((at - base) * FPS)
	lines = [f'[sub_resource type="Resource" id="cue_{name}"]', 'script = ExtResource("3")', f"frame = {frame}", f'kind = &"{kind}"', f"scope = {scope}"]
	return name, lines + [f"{k} = {v}" for k, v in more.items()]


def named(text):
	return f'&"{text}"'


cues = [
	cue("charge", 0, "charge"),
	cue("takeover", 0, "takeover"),
	cue("face", 0, "camera_move", name=named("ult_face")),
	cue("clip", 0, "clip", name=named("imported/Ani_Skill03")),
	cue("sweep", BURST, "camera_move", name=named("ult_sweep")),
	cue("burst", BURST, "burst"),
	cue("dim_in", BURST, "overlay", name=named("in")),
	cue("band_in", BURST, "banner", name=named("in")),
	cue("dim_out", BAND_OUT, "overlay", name=named("out")),
	cue("band_out", BAND_OUT, "banner", name=named("out")),
	cue("cuts", CUTS, "camera_move", name=named("acheron_ult")),
	cue("swing", 1.92, "swing"),
	cue("swing_2", 2.36, "swing"),
	cue("swing_3", HIT_1, "swing"),  # keep a cue on the hit itself: the first blow lands when the last opening cue is over, not at contact_frame
	cue("number", None, "number", 1),
	cue("stop", HIT_1, "hitstop", 3, frames=3, amount=1.0),  # amount 1: she cuts on, only the enemies are held
	cue("stop_last", HIT_2, "hitstop", 2, frames=6),
	cue("sound", None, "sfx", 1),
	cue("spark", None, "vfx", 1, own_shake="true"),
	cue("flash", None, "flash", 1),
	cue("return", HOME, "return", 2),
	cue("idle", HOME, "camera_shot", 2, name=named("idle")),
]
beats = [("windup", 0, BURST, "0.9, 0.55, 0.2"), ("draw", BURST, CUTS, "0.6, 0.35, 0.8"), ("cuts", CUTS, HIT_1, "0.35, 0.75, 0.4"),
	("hits", HIT_1, HIT_2, "0.9, 0.25, 0.25"), ("follow", HIT_2, HOME, "0.9, 0.8, 0.3")]

out = ['[gd_resource type="Resource" script_class="MoveTimeline" format=3]', "",
	'[ext_resource type="Script" path="res://game/content_types/move_timeline.gd" id="1"]',
	'[ext_resource type="Script" path="res://game/content_types/timeline_beat.gd" id="2"]',
	'[ext_resource type="Script" path="res://game/content_types/timeline_cue.gd" id="3"]', ""]
for name, a, b, color in beats:
	out += [f'[sub_resource type="Resource" id="beat_{name}"]', 'script = ExtResource("2")', f'name = &"{name}"',
		f"start_frame = {round(a * FPS)}", f"end_frame = {round(b * FPS)}", f"color = Color({color}, 1)", ""]
for _, lines in cues:
	out += lines + [""]
out += ["[resource]", 'script = ExtResource("1")', 'id = &"acheron_ultimate"', f"fps = {FPS}", f"contact_frame = {round(HIT_1 * FPS)}",
	f"fallback_hit_gap_frames = {round(GAP * FPS)}", "hits_in_turn = true", "hits_in_rounds = true",
	'beats = Array[ExtResource("2")]([' + ", ".join(f'SubResource("beat_{b[0]}")' for b in beats) + "])",
	'cues = Array[ExtResource("3")]([' + ", ".join(f'SubResource("cue_{c[0]}")' for c in cues) + "])"]
open(OUT + "timelines/acheron_ultimate.tres", "w").write("\n".join(out) + "\n")

# The camera: clip time, looks at (0 = her, 3 = the middle of the enemies), back, side, height, look height, look share, tilt, lens, ease.
# back below 0 = in front of her. Two keys on one frame are a cut. A freeze holds her but not the camera, so later cuts come a little late.
KEYS = [
	(CUTS, 0, -3.0, 1.9, 0.7, 1.0, 0.0, 4.0, 42.0, 0),
	(2.93, 0, -2.6, -1.0, 0.9, 1.0, 0.0, -3.0, 40.0, 1),
	(2.93, 3, 3.4, 1.9, 1.3, 1.2, 0.3, 4.0, 44.0, 0),
	(HIT_2, 3, 2.9, 1.7, 1.0, 1.2, 0.3, 6.0, 40.0, 7),
	(HIT_2 + 0.12, 3, 3.8, 2.0, 1.2, 1.2, 0.3, 2.0, 46.0, 2),
	(SHEATHE, 3, 4.3, 2.4, 1.5, 1.2, 0.3, 0.0, 44.0, 5),
	(SHEATHE, 3, 3.3, -1.1, 0.9, 1.05, 0.0, -2.0, 40.0, 0),
	(HOME, 3, 2.7, -0.7, 1.2, 1.15, 0.0, 0.0, 38.0, 5),
]
out = ['[gd_resource type="Resource" script_class="CameraMove" format=3]', "",
	'[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]',
	'[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]', ""]
fields = ["look_at", "back", "side", "height", "look_height", "look_share", "roll_degrees", "fov", "ease"]
for i, key in enumerate(KEYS):
	out += [f'[sub_resource type="Resource" id="key_{i}"]', 'script = ExtResource("2")', f"frame = {round((key[0] - CUTS) * FPS)}", "anchor = 0"]
	out += [f"{f} = {v}" for f, v in zip(fields, key[1:])] + ["size_from = 1", ""]
out += ["[resource]", 'script = ExtResource("1")', f"fps = {FPS}",
	'keys = Array[ExtResource("2")]([' + ", ".join(f'SubResource("key_{i}")' for i in range(len(KEYS))) + "])", 'return_shot = &""', "heroes_only = true"]
open(OUT + "camera/moves/acheron_ult.tres", "w").write("\n".join(out) + "\n")
