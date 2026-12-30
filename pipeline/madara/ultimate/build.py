"""Writes the timing of Madara's ultimate into its game files: scenery, timeline, cameras and its sounds.
Run from the repo's top folder: python3 pipeline/madara/ultimate/build.py . All times are game seconds; see shot-table.md.
The shots, the two hits and the scenery's own cameras are in make_set.py; the body is made by ../make_ultimate.gd."""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import make_set
from make_set import HIT1, HIT2, LANDS, SHOTS

P = Path("content/presentation")
SOUND_FILE = Path("content/audio/sounds/madara.tres")
OVER = SHOTS["dust"][1]  # the arena and the usual camera come back
f = lambda s: round(s * 60)
at = lambda shot: SHOTS[shot][0]

# --- cameras on him: (seconds into the shot, back, side, height from his head, roll, fov, place x, place y). Minus back = in front.
CAMERAS = {
    "sign": [(0, -0.94, 0.34, -0.18, 0, 36, 0.06, 0.05), (0.45, -0.98, 0.37, -0.22, 0, 36, 0.06, 0.07), (1.15, -1.85, 0.74, -0.62, -2, 38, 0.0, 0.34),
             (1.50, -2.15, 0.86, -0.72, -2, 38, 0.0, 0.38)],
    "face": [(0, -1.02, 0.34, -0.12, 0, 33, 0.14, 0.06), (1.8, -0.78, 0.26, -0.10, 0, 33, 0.12, 0.05)],
    "dust": [(0, -2.05, -0.70, -0.62, 0, 40, 0.0, 0.30), (1.15, -2.18, -0.74, -0.62, 0, 40, 0.0, 0.30)],
}
SET_SHOTS = ["tilt", "land", "second", "gap", "crack", "seam", "crash"]  # seen by a marker of the scenery, <shot>_to


def move_file(name, keys):
    out = '''[gd_resource type="Resource" script_class="CameraMove" format=3]

[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]
[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]

'''
    for i, lines in enumerate(keys):
        out += f'[sub_resource type="Resource" id="key_{i}"]\nscript = ExtResource("2")\n{lines}\n\n'
    refs = ", ".join(f'SubResource("key_{i}")' for i in range(len(keys)))
    out += f'''[resource]
script = ExtResource("1")
fps = 30
keys = Array[ExtResource("2")]([{refs}])
return_shot = &""
heroes_only = true
flows = true
hides_tags = true
numbers_follow = true
'''
    (P / f"camera/moves/madara_ult_{name}.tres").write_text(out)


def cameras():
    for name, keys in CAMERAS.items():
        move_file(name, [f'''frame = {round(s * 30)}
anchor = 0
look_at = 0
back = {float(back)}
side = {float(side)}
height = {float(height)}
look_share = 0.0
roll_degrees = {float(roll)}
fov = {float(fov)}
path = 0
ease = 0
size_from = 1
from_head = true
screen_place = Vector2({x}, {y})''' for s, back, side, height, roll, fov, x, y in keys])
    for name in SET_SHOTS:
        a, b = SHOTS[name]
        move_file(name, [f'frame = {n}\nanchor = 0\nlook_at = 0\nfov = 60.0\nset_view = &"{name}_to"' for n in (0, round((b - a) * 30))])
    rig = P / "camera/camera_rig.tres"
    text = rig.read_text()
    text = re.sub(r'\[ext_resource [^\n]*id="madara_ult[^\n]*\n', "", text)
    text = re.sub(r'&"madara_ult[^\n]*\n', "", text)
    names = list(CAMERAS) + SET_SHOTS
    files = "".join(f'[ext_resource type="Resource" path="res://content/presentation/camera/moves/madara_ult_{n}.tres" id="madara_ult_{n}"]\n' for n in names)
    text = text.replace('[ext_resource type="Resource" path="res://content/presentation/camera/moves/madara_basic_face.tres"', files + '[ext_resource type="Resource" path="res://content/presentation/camera/moves/madara_basic_face.tres"')
    text = text.replace('&"madara_basic_face": ', "".join(f'&"madara_ult_{n}": ExtResource("madara_ult_{n}"),\n' for n in names) + '&"madara_basic_face": ')
    rig.write_text(text)


# --- sounds: key -> (file, dB, extra lines). Real files only, cut by make_sounds.py. ---------------------------------
S1 = "res://assets/audio/madara/sfx/%s.ogg"
SOUNDS = {"madara_" + n: (n, db, extra) for n, db, extra in [("ult_dark", -5.0, ""), ("ult_sink", -2.0, ""), ("ult_close", -3.0, ""), ("ult_land", 0.0, "duck_seconds = 1.0\n"),
    ("ult_touch", -2.0, ""), ("ult_crash", 2.0, "duck_seconds = 2.0\n"), ("ult_crumbs", -10.0, "")]}


def sounds():
    text = SOUND_FILE.read_text()
    text = re.sub(r'\[sub_resource type="Resource" id="madara_ult_[a-z_]+"\]\n(?:[^\n]+\n)+\n', "", text)
    text = re.sub(r', SubResource\("madara_ult_[a-z_]+"\)', "", text)
    new = ""
    for name, (file, db, extra) in SOUNDS.items():
        new += f'[sub_resource type="Resource" id="{name}"]\nscript = ExtResource("2_ent")\nkey = &"{name}"\npath = "{S1 % file}"\nvolume_db = {db}\n{extra}\n'
    head, tail = text.split("[resource]\n")
    tail = re.sub(r"(\nsounds = [^\n]*)\]\)", lambda m: m[1] + "".join(f', SubResource("{n}")' for n in SOUNDS) + "])", tail)
    SOUND_FILE.write_text(head + new + "[resource]\n" + tail)


# --- the timeline: (game second, kind, extra lines) ------------------------------------------------------------------
quoted = lambda name: f'name = &"{name}"'
face = lambda name, look, cut="": quoted(name) + f'\n{cut}look = &"{look}"'
gust = lambda way, amount, seconds: quoted(way) + f"\namount = {amount}\nwho = 1\nframes = {f(seconds)}"
CUT = "cut = true\n"
SET_LINES = ", ".join(f'"{f(a) - f(HIT1)}>{f(b) - f(HIT1)} {name}"' for name, (a, b) in SHOTS.items())

CUES = [
    (0.0, "charge", ""), (0.0, "takeover", ""), (0.0, "music", quoted("out") + f'\nframes = {f(OVER)}\npath = PackedStringArray("fade 0.4", "back 0.15")'),
    (0.0, "fx_schedule", quoted("madara_ult_splash")), (0.08, "banner", quoted("in")), (at("sign") - 0.15, "banner", quoted("out")),
    (0.0, "steer", f'who = 1\npath = PackedStringArray("6 rest", "{f(OVER)} rest", "{f(OVER) + 20} free")'),
    (at("sign") - 0.02, "clip", quoted("custom/Madara_Ultimate_TengaiShinsei")),
    # 1. the sign, the light goes, his arms fold
    (at("sign"), "set", quoted("tengai") + f"\npath = PackedStringArray({SET_LINES})"),
    (at("sign") - 0.02, "camera_move", quoted("madara_ult_sign")), (at("sign") - 0.02, "face", face("focused", "target", CUT)),
    (1.12, "sfx", quoted("madara_ult_dark")), (1.42, "sfx", quoted("madara_vo_ult_fall")),
    (1.12, "gust", gust("up", 1.0, 1.0)), (1.12, "gust", gust("away", 0.55, 1.0)),
    # 2. the long tilt
    (at("tilt") - 0.02, "camera_move", quoted("madara_ult_tilt")), (at("tilt"), "sfx", quoted("madara_ult_sink")), (at("tilt") + 2.6, "sfx", quoted("madara_ult_crumbs")),
    (at("tilt") + 0.1, "look", quoted("First") + f"\nwho = 0\nframes = {f(4.6)}"),
    # 3. it lands on them and hangs
    (at("land") - 0.02, "camera_move", quoted("madara_ult_land")), (HIT1 - 0.22, "react", quoted("brace")),
    (HIT1, "number*", ""), (HIT1, "hitstop", "frames = 3"), (HIT1, "react", quoted("knockdown")), (HIT1, "jolt", "amount = 1.2\nframes = 36"), (HIT1, "sfx", quoted("madara_ult_land") + "\nmuffled = true"),
    # 4. the question
    (at("face") - 0.02, "camera_move", quoted("madara_ult_face")), (at("face") - 0.02, "face", face("neutral", "target", CUT)),
    (at("face") + 0.1, "gust", gust("away", 0.4, 1.0)), (at("face") + 0.3, "sfx", quoted("madara_vo_ult_second")), (at("face") + 0.85, "face", face("half_smile", "target")), (at("second") - 0.18, "face", face("half_smile", "away")),
    (at("face") + 1.1, "react", quoted("get_up")),
    # 5 and 6. the second rock, the gap closes
    (at("second") - 0.02, "camera_move", quoted("madara_ult_second")), (at("crack") - 3.05, "sfx", quoted("madara_ult_close")),
    (at("gap") - 0.02, "camera_move", quoted("madara_ult_gap")), (at("crack") - 0.02, "camera_move", quoted("madara_ult_crack")), (at("crack"), "sfx", quoted("madara_ult_touch")),
    # 7. they touch, then the blow goes through
    (LANDS - 0.02, "camera_move", quoted("madara_ult_seam")), (LANDS, "jolt", "amount = 1.0\nframes = 24"), (LANDS, "sfx", quoted("madara_ult_land")),
    (HIT2 - 0.02, "camera_move", quoted("madara_ult_crash")), (HIT2, "hitstop", "frames = 6"), (HIT2, "react", quoted("launch")), (HIT2, "jolt", "amount = 1.5\nframes = 40"),
    (HIT2, "sfx", quoted("madara_ult_crash")),
    # 8. him, the late wind, home
    (at("dust") - 0.02, "camera_move", quoted("madara_ult_dust")), (at("dust") - 0.02, "face", face("neutral", "target", CUT)), (at("dust") + 0.1, "gust", gust("toward", 0.7, 0.9)),
    (at("dust"), "sfx", quoted("madara_ult_crumbs")), (at("dust"), "react", quoted("get_up")),
    (OVER - 0.03, "lights_up", ""), (OVER - 0.03, "return", ""), (OVER - 0.03, "camera_shot", quoted("idle")),
]
BEATS = [("card", 0, at("sign"))] + [(n, a, b) for n, (a, b) in SHOTS.items()] + [("return", OVER, OVER + 0.5)]
COLORS = ["0.35, 0.5, 0.9", "0.2, 0.75, 0.85", "0.6, 0.6, 0.65", "0.95, 0.6, 0.2", "0.85, 0.3, 0.3", "0.35, 0.75, 0.4"]


def timeline():
    out = '[gd_resource type="Resource" script_class="MoveTimeline" format=3]\n\n'
    for i, s in enumerate(["move_timeline", "timeline_beat", "timeline_cue"], 1):
        out += f'[ext_resource type="Script" path="res://game/content_types/{s}.gd" id="{i}"]\n'
    out += "\n"
    for i, (n, a, b) in enumerate(BEATS):
        out += f'[sub_resource type="Resource" id="beat_{i}"]\nscript = ExtResource("2")\nname = &"{n}"\nstart_frame = {f(a)}\nend_frame = {f(b)}\ncolor = Color({COLORS[i % 6]}, 1)\n\n'
    for i, (s, kind, extra) in enumerate(CUES):
        # before hit 1: the move's clock. From hit 1 on: its own clock. From hit 2 on: that one's. A star: on every hit.
        scope = 1 if kind.endswith("*") else 2 if s >= HIT2 else 3 if s >= HIT1 else 0
        if kind == "lights_up":  # it comes once, so it counts from the first hit
            scope = 3
        base = f(HIT2) if scope == 2 else f(HIT1)
        out += f'[sub_resource type="Resource" id="cue_{i}"]\nscript = ExtResource("3")\nframe = {f(s) - base}\nkind = &"{kind.strip("*")}"\nscope = {scope}\n{extra}\n\n'.replace("\n\n\n", "\n\n")
    ref = lambda n, c: ", ".join(f'SubResource("{n}_{i}")' for i in range(c))
    out += f'''[resource]
script = ExtResource("1")
id = &"madara_ultimate"
fps = 60
contact_frame = {f(HIT1)}
fallback_hit_gap_frames = {f(HIT2) - f(HIT1)}
hits_in_turn = true
hits_in_rounds = true
no_impact_drawing = true
beats = Array[ExtResource("2")]([{ref("beat", len(BEATS))}])
cues = Array[ExtResource("3")]([{ref("cue", len(CUES))}])
'''
    (P / "timelines/madara_ultimate.tres").write_text(out)


if __name__ == "__main__":
    if "--timing" not in sys.argv:
        make_set.write()
    cameras()
    sounds()
    timeline()
