"""Writes Kafka's ultimate: its timeline and its camera move. Run from the project folder: python3 pipeline/kafka/ultimate/build.py
Times are seconds into the clip Ani_Skill03. Her two big poses land at 1.40 and 2.65 (content/clip_marks/kafka.tres), so the damage does too.
Adapted from pipeline/acheron/ultimate/build.py."""
FPS = 60
HIT_1, HIT_2 = 1.4, 2.65
GAP = HIT_2 - HIT_1
BURST, BAND_OUT, CUTS, HOME = 0.45, 1.1, 1.15, 3.7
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
	cue("cuts", CUTS, "camera_move", name=named("kafka_ult")),
	cue("swing", 1.28, "swing"),
	cue("swing_2", HIT_1, "swing"),  # keep a cue on the hit itself: the first blow lands when the last opening cue is over, not at contact_frame
	cue("number", None, "number", 1),
	cue("stop", HIT_1, "hitstop", 3, frames=3, amount=1.0),  # amount 1: she moves on, only the enemies are held
	cue("stop_last", HIT_2, "hitstop", 2, frames=6),
	cue("sound", None, "sfx", 1),
	cue("spark", None, "vfx", 1, own_shake="true"),
	cue("flash", None, "flash", 1),
	cue("return", HOME, "return", 2),
	cue("idle", HOME, "camera_shot", 2, name=named("idle")),
]
beats = [("windup", 0, BURST, "0.9, 0.55, 0.2"), ("call", BURST, CUTS, "0.6, 0.35, 0.8"), ("aim", CUTS, HIT_1, "0.35, 0.75, 0.4"),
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
out += ["[resource]", 'script = ExtResource("1")', 'id = &"kafka_ultimate"', f"fps = {FPS}", f"contact_frame = {round(HIT_1 * FPS)}",
	f"fallback_hit_gap_frames = {round(GAP * FPS)}", "hits_in_turn = true", "hits_in_rounds = true",
	'beats = Array[ExtResource("2")]([' + ", ".join(f'SubResource("beat_{b[0]}")' for b in beats) + "])",
	'cues = Array[ExtResource("3")]([' + ", ".join(f'SubResource("cue_{c[0]}")' for c in cues) + "])"]
open(OUT + "timelines/kafka_ultimate.tres", "w").write("\n".join(out) + "\n")

# The camera: clip time, looks at (0 = her, 3 = the middle of the enemies), back, side, height, look height, look share, tilt, lens, ease.
# back below 0 = in front of her. Two keys on one frame are a cut. A freeze holds her but not the camera, so later cuts come a little late.
KEYS = [  # behind her and to one side all the way, so she and the enemies stay in the same picture
	(CUTS, 3, 3.6, 2.2, 1.3, 1.2, 0.3, 3.0, 46.0, 0),
	(HIT_1, 3, 3.0, 1.8, 1.1, 1.2, 0.3, 5.0, 42.0, 7),
	(HIT_1 + 0.12, 3, 3.6, 2.1, 1.25, 1.2, 0.3, 2.0, 46.0, 2),
	(HIT_2 - 0.1, 3, 3.3, 1.7, 1.1, 1.2, 0.3, -2.0, 43.0, 5),
	(HIT_2, 3, 2.9, 1.6, 1.0, 1.2, 0.3, -5.0, 40.0, 7),
	(HIT_2 + 0.12, 3, 3.8, 2.0, 1.25, 1.2, 0.3, -2.0, 47.0, 2),
	(HOME, 3, 4.1, 2.3, 1.45, 1.2, 0.3, 0.0, 44.0, 5),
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
open(OUT + "camera/moves/kafka_ult.tres", "w").write("\n".join(out) + "\n")
