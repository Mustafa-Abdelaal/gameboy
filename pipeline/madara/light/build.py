"""Writes the data of Madara's light from ONE list of moments, so the camera, the fire, the sounds and the hits can't drift apart.
All frames count from the start of the move, 60 a second. After changing a moment run it, then rebuild his body clip:
  python3 pipeline/madara/light/build.py && tools/heavy.sh tools/godot.sh headless --script res://pipeline/madara/make_light.gd
Shot table: docs/plans/madara-moves.md. Animation and look, not gameplay."""
import re

FPS = 60
FIRE = 76        # the small flame at his lips (the effect starts here)
STREAM = 102     # cut: the stream leaves his mouth, seen from above
TRAVEL = 132     # cut: beside the front of the fire, over the ground
CONTACT = 170    # cut: behind the enemies, the wave comes
HIT = 182        # it hits, the picture stops
HOLD = 8
WALL = 197       # cut: past him, the wall burns over them
GAP = 16         # frames between the four hits
SINK = 238       # the wall starts to sink, no cut
HOME = 292       # the camera eases back
END = 312        # 5.2 s
LAST = HIT + 3 * GAP


def fire(frame):
    """Seconds on the fire's own clock: it doesn't count the stop on the hit."""
    return round((frame - FIRE - (HOLD if frame > HIT else 0)) / FPS, 3)


LOOK = {
    "night_start": fire(STREAM), "night_end": fire(TRAVEL), "travel_start": fire(TRAVEL), "open_start": fire(CONTACT), "open_seconds": 0.35,
    "arrive": fire(HIT), "hold_seconds": round(HOLD / FPS, 3), "roll_start": fire(WALL), "break_start": fire(SINK), "break_seconds": round((HOME - SINK) / FPS, 3),
    "burn_start": fire(SINK - 14), "burn_seconds": round((END - 4 - SINK + 14) / FPS, 3), "burnt_until": fire(HOME - 6), "total_seconds": fire(END),
    "wall_end_beyond": 4.5, "stream_root": 0.055, "stream_from": 0.2, "stream_to": 0.27, "travel_from": 1.6, "travel_reach": 0.75, "travel_curve": 1.25,
    "travel_width_from": 2.4, "travel_width_to": 10.0, "travel_height_from": 2.4, "travel_height_to": 7.5, "travel_trail": 8.0, "travel_glow": 0.8,
    "contact_width": 22.0, "contact_height": 2.0, "contact_from": 13.0, "contact_before": 6.0, "contact_push": 5.0, "sink_height": 0.07, "smoke_height": 6.0, "smoke_amount": 0.7,
    "burnt": 0.5, "dusk_light": 0.4, "tone_out_seconds": 0.8, "rock_seconds": 0.7, "rock_count": 120, "patch_count": 26, "ember_count": 110,
    "wall_dark_top": 1.6, "stream_floor": 5.5, "stream_white": 0.8, "stream_light": 4.0, "travel_floor": 0.6, "run_depth": 2.8, "run_lean": 1.5,
    "run_rock_size": 1.2, "run_rock_heap": 0.6, "run_rock_seconds": 0.45, "streak_size": 1.6, "sky_share": 1.0, "sky_waits": 0.2, "sky_radius": 45.0,
    "colour_sky_low": "Color(0.5, 0.2, 0.08, 1)", "colour_sky_high": "Color(0.1, 0.04, 0.05, 1)",
}

ACTOR, FOES = 0, 3
LINEAR, IN_OUT, OUT = 0, 5, 2
# frame, from, looks at, back, side, height, look_height, look_share, look_ahead, fov, ease. Two rows on one frame = a cut.
CAMERA = [
    (STREAM, ACTOR, ACTOR, -1.87, 2.08, 1.45, 0.85, 0, 0.6, 44, LINEAR),
    (TRAVEL, ACTOR, ACTOR, -2.1, 2.3, 1.15, 0.78, 0, 0.85, 46, LINEAR),
    (TRAVEL, ACTOR, ACTOR, 0.0, 5.0, 0.7, 1.4, 0, 1.8, 60, LINEAR),
    (CONTACT, ACTOR, ACTOR, -3.4, 6.6, 0.6, 2.4, 0, 5.2, 62, LINEAR),
    (CONTACT, FOES, ACTOR, 9.4, -3.6, 0.5, 2.1, 0, 2.0, 46, LINEAR),
    (HIT, FOES, ACTOR, 8.8, -3.6, 0.5, 2.2, 0, 2.0, 46, LINEAR),
    (WALL, FOES, ACTOR, 10.4, -3.6, 0.55, 2.5, 0, 2.0, 50, LINEAR),
    (WALL, ACTOR, FOES, 4.5, 2.4, 0.7, 2.5, 0.6, 0, 42, LINEAR),
    (SINK, ACTOR, FOES, -1.0, 2.2, 0.7, 2.3, 1, 0, 48, LINEAR),
    (HOME, ACTOR, FOES, -1.3, 1.9, 1.0, 2.1, 1, 0, 47, OUT),
]

MOVE, EACH, LAST_HIT, FIRST = 0, 1, 2, 3
HE, THEY = 1, 0
# frame of the move (scope MOVE) or frames from the hit (the others), kind, scope, the rest
CUES = [
    (0, "fx_schedule", MOVE, {"name": "madara_light"}), (0, "camera_move", MOVE, {"name": "madara_light"}),
    (0, "steer", MOVE, {"who": HE, "path": ["20 rest", f"{HOME - 20} rest", f"{HOME} free"]}),
    (0, "face", MOVE, {"name": "neutral", "cut": True, "look": "target"}), (0, "sfx", MOVE, {"name": "madara_vo_light"}),
    (0, "hud", MOVE, {"name": "hide"}), (HOME, "hud", MOVE, {"name": "show"}),
    (12, "gust", MOVE, {"name": "up", "amount": 0.45, "who": HE, "frames": 60}), (52, "gust", MOVE, {"name": "up", "amount": 0.5, "who": HE, "frames": 40}),
    (76, "gust", MOVE, {"name": "up", "amount": 1.1, "who": HE, "frames": 26}), (STREAM, "gust", MOVE, {"name": "away", "amount": 1.3, "who": HE, "frames": 44}),
    (WALL, "gust", MOVE, {"name": "away", "amount": 0.8, "who": HE, "frames": 60}),
    (26, "light", MOVE, {"name": "fire", "amount": 0.12, "place": 1, "path": ["in 36", "hold 8", "out 16"]}),
    (82, "light", MOVE, {"name": "fire", "amount": 0.55, "place": 1, "path": ["in 10", "hold 36", "out 14"]}),
    (WALL, "light", MOVE, {"name": "fire", "amount": 1.2, "place": 1, "path": ["in 4", "hold 30", "out 24"]}),
    (SINK, "light", MOVE, {"name": "fire", "amount": 0.8, "place": 2, "path": ["in 6", "hold 12", "out 40"]}),
    (26, "face", MOVE, {"name": "focused", "look": "target"}), (80, "face", MOVE, {"name": "surprised", "cut": True, "look": "camera"}),
    (84, "face", MOVE, {"name": "shout", "look": "target"}), (SINK, "face", MOVE, {"name": "focused", "look": "target"}),
    (38, "music", MOVE, {"name": "out", "frames": HIT - 38, "path": ["fade 0.4", "back 0.15"]}),
    (88, "sfx", MOVE, {"name": "madara_light_stream"}), (HIT - 72, "sfx", MOVE, {"name": "madara_light_run"}), (SINK, "sfx", MOVE, {"name": "madara_light_out"}),
    (-12, "react", FIRST, {"name": "brace"}),
    (0, "impact", FIRST, {"frames": 3}), (0, "hitstop", FIRST, {"tier": "heavy", "frames": HOLD}), (-4, "react", FIRST, {"name": "heavy"}),
    (0, "sfx", FIRST, {"name": "madara_light_hit"}), (2, "sfx", FIRST, {"name": "madara_light_rumble"}), (0, "jolt", MOVE, {"at": STREAM + 1, "amount": 0.7, "frames": 16}), (0, "jolt", MOVE, {"at": HIT - 1, "amount": 1.5, "frames": 30}),
    # He is bent back 4 frames before the hit, hangs there while the picture stands still, and is then thrown.
    (-4, "path", FIRST, {"path": ["4 away 0.5 down 0.15 spin 0.11 out", "10 up 0.8 away 2.0 spin 0.15 rise", "20 away 2.9 spin 0.06 fall", "34 away 3.0 spin 0 out", "52 away 3.0 spin 0", "116 home in_out"]}),
    (GAP, "react", FIRST, {"name": "light"}), (2 * GAP, "react", FIRST, {"name": "light"}),
    (GAP, "sfx", FIRST, {"name": "hit_light"}), (2 * GAP, "sfx", FIRST, {"name": "hit_light"}),
    (0, "number", EACH, {}), (0, "shake", EACH, {"tier": "light"}), (0, "shake", FIRST, {"tier": "heavy"}),
    (0, "react", LAST_HIT, {"name": "knockdown"}), (0, "flash", LAST_HIT, {}), (0, "shake", LAST_HIT, {"tier": "heavy"}),
    (0, "sfx", LAST_HIT, {"name": "madara_light_last"}), (HOME - LAST - 24, "react", LAST_HIT, {"name": "get_up"}),
]
BEATS = [("sign", 0, 26, "0.35, 0.5, 0.9"), ("hold", 26, 52, "0.2, 0.75, 0.85"), ("gather", 52, 76, "1, 0.95, 0.5"), ("release", 76, TRAVEL, "0.95, 0.6, 0.2"),
         ("strike", TRAVEL, SINK, "0.85, 0.3, 0.3"), ("settle", SINK, END, "0.35, 0.75, 0.4")]


def value(key, v):
    if key == "path":
        return "PackedStringArray(%s)" % ", ".join('"%s"' % line for line in v)
    if isinstance(v, bool):
        return str(v).lower()
    return '&"%s"' % v if isinstance(v, str) else str(v)


def timeline(path):
    out = ['[gd_resource type="Resource" script_class="MoveTimeline" format=3]\n']
    out += ['[ext_resource type="Script" path="res://game/content_types/%s.gd" id="%d"]' % (n, i + 1) for i, n in enumerate(["move_timeline", "timeline_beat", "timeline_cue"])]
    for i, (name, a, b, colour) in enumerate(BEATS):
        out.append(f'\n[sub_resource type="Resource" id="beat_{i}"]\nscript = ExtResource("2")\nname = &"{name}"\nstart_frame = {a}\nend_frame = {b}\ncolor = Color({colour}, 1)')
    for i, (frame, kind, scope, rest) in enumerate(CUES):
        rest = dict(rest)
        frame = rest.pop("at", frame) - (HIT if scope == MOVE else 0)
        lines = "".join(f"\n{k} = {value(k, v)}" for k, v in rest.items())
        out.append(f'\n[sub_resource type="Resource" id="cue_{i}"]\nscript = ExtResource("3")\nframe = {frame}\nkind = &"{kind}"\nscope = {scope}{lines}')
    subs = lambda word, n: ", ".join(f'SubResource("{word}_{i}")' for i in range(n))
    out.append(f'\n[resource]\nscript = ExtResource("1")\nid = &"madara_light"\nfps = {FPS}\ncontact_frame = {HIT}\nfallback_hit_gap_frames = {GAP}\none_clip = true\n'
               f'beats = Array[ExtResource("2")]([{subs("beat", len(BEATS))}])\ncues = Array[ExtResource("3")]([{subs("cue", len(CUES))}])\n')
    open(path, "w").write("\n".join(out))


def camera(path):
    """Keeps the keys of the set-up (key_0 to key_6) as they are in the file."""
    text = open(path).read()
    out = text[:text.index('[sub_resource type="Resource" id="key_7"]')]
    fields = ["frame", "anchor", "look_at", "back", "side", "height", "look_height", "look_share", "look_ahead", "fov", "ease"]
    for i, row in enumerate(CAMERA):
        out += f'[sub_resource type="Resource" id="key_{i + 7}"]\nscript = ExtResource("2")\npath = 0\nsize_from = {1 if row[0] < TRAVEL else 0}\n'
        out += "".join(f"{k} = {v}\n" for k, v in zip(fields, row)) + "\n"
    keys = ", ".join(f'SubResource("key_{i}")' for i in range(7 + len(CAMERA)))
    tail = text[text.index("[resource]"):]
    open(path, "w").write(out + re.sub(r"\(\[SubResource.*\]\)", lambda _: f"([{keys}])", tail))


def numbers(path, new):
    text = open(path).read()
    for key, v in new.items():
        text, n = re.subn(rf"(?m)^{key} = .*$", f"{key} = {v}", text)
        text += "" if n else f"{key} = {v}\n"
    open(path, "w").write(text)


timeline("content/presentation/timelines/madara_light.tres")
camera("content/presentation/camera/moves/madara_light.tres")
numbers("content/presentation/madara_fire_tsunami.tres", LOOK)
marks = "content/clip_marks/madara.tres"  # these, not the timeline's contact frame, decide when a hit lands
text = open(marks).read()
line = '"custom/Madara_Light_GreatFire": PackedFloat32Array(%s)' % ", ".join(str(round((HIT + GAP * i) / FPS, 3)) for i in range(4))
open(marks, "w").write(re.sub(r'"custom/Madara_Light_GreatFire": PackedFloat32Array\(.*?\)', line, text))
numbers("content/presentation/fx_schedules/madara_light.tres", {"seconds": round((END - FIRE) / FPS, 3)})
print("light: %.2f s, hits at %s" % (END / FPS, [HIT + GAP * i for i in range(4)]))
