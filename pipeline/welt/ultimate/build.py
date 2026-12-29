"""Writes the timing of Welt's ultimate into its game files: timeline, effect schedules, cameras and backdrop.
Run from the repo's top folder: python3 pipeline/welt/ultimate/build.py . All times are game seconds; see shot-table.md."""
import re
from pathlib import Path

P = Path("content/presentation")
HIT1, HIT2 = 3.60, 9.15
LANDS = 8.98  # when hit 2 really lands in the film: the opening's own effects run on this clock, hits come 0.15 s early
CUT = {"side": 1.28, "low": 2.45, "hole": 3.43, "fall": 4.85, "slash": 5.98, "face": 6.90, "arena": 7.17}
END_HOME = 0.98  # seconds after the blast that he goes home; the blast plate is black then

# --- cameras: (frame at 30 a second, back, side, height, roll, fov, place x, place y) -------------------------------
CAMERAS = {
    "wide": dict(anchor=0, look=0, head=True, keys=[
        (0, 1.60, 2.35, -0.22, 0, 34, -0.50, 0.62), (18, 1.50, 2.20, -0.25, -1, 34, -0.51, 0.63), (36, 1.36, 2.02, -0.30, -3, 33, -0.52, 0.66)]),
    "low": dict(anchor=0, look=0, head=True, keys=[
        (0, -1.02, 0.86, -0.80, -27, 41, 0.26, 0.72), (15, -0.84, 0.75, -0.88, -31, 42, 0.26, 0.78), (30, -0.62, 0.62, -0.98, -38, 44, 0.22, 0.80)]),
    "hole": dict(anchor=3, look=0, head=False, look_height=1.0, keys=[
        (0, 0, -11.5, 1.2, 0, 36, 0.74, -0.34), (20, 0, -9.0, 1.2, 5, 34, 0.76, -0.38), (44, 0, -6.0, 1.2, 14, 30, 0.86, -0.46), (76, 0, -4.0, 1.2, 30, 24, 0.95, -0.58)]),
    "face": dict(anchor=0, look=3, head=True, size_from=1, numbers_follow=True, keys=[
        (0, 0.70, 0.25, 0.05, 3, 34, -0.56, 0.44), (14, 0.82, 0.30, 0.04, 2, 34, -0.55, 0.46), (36, 1.40, 0.56, 0.00, 0, 35, -0.40, 0.54),
        (54, 1.92, 0.84, -0.03, -1, 36, -0.28, 0.62), (62, 1.98, 0.87, -0.03, -1, 36, -0.27, 0.62), (118, 1.86, 0.82, -0.02, 0, 36, -0.27, 0.62)]),
}


def key(i, k, c):
    f, back, side, height, roll, fov, x, y = k
    return f'''[sub_resource type="Resource" id="key_{i}"]
script = ExtResource("2")
frame = {f}
anchor = {c["anchor"]}
look_at = {c["look"]}
back = {back}
side = {side}
height = {height}
look_height = {c.get("look_height", 0.0)}
look_share = 0.0
roll_degrees = {float(roll)}
fov = {float(fov)}
path = 0
ease = 0
size_from = {c.get("size_from", 0)}
from_head = {str(c["head"]).lower()}
screen_place = Vector2({x}, {y})

'''


def cameras():
    for name, c in CAMERAS.items():
        n = len(c["keys"])
        out = '''[gd_resource type="Resource" script_class="CameraMove" format=3]

[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]
[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]

''' + "".join(key(i, k, c) for i, k in enumerate(c["keys"]))
        out += f'''[resource]
script = ExtResource("1")
fps = 30
keys = Array[ExtResource("2")]([{", ".join(f'SubResource("key_{i}")' for i in range(n))}])
return_shot = &""
heroes_only = true
flows = true
'''
        if c.get("numbers_follow"):
            out += "numbers_follow = true\n"
        (P / f"camera/moves/welt_ult_{name}.tres").write_text(out)


# --- effect schedules: file -> [(scene, start, seconds, attach, extra lines)] ---------------------------------------
FX = "res://assets/effects/welt/welt_ult_%s.tscn"
V = CUT["low"]
SCHEDULES = {
    "": [("splash", 0.0, CUT["side"] + 0.02, 3, "")],
    "_cane": [("gather", 1.28, 1.21, 7, ""), ("glass_night", 1.26, 1.23, 5, ""), ("ribbon", 1.36, 1.1, 5, ""),
              ("cane_pink", CUT["low"] - 0.02, CUT["hole"] - 0.24 - CUT["low"], 7, ""), ("plate_hand", CUT["hole"] - 0.24, 0.25, 5, "")],
    "_hole": [("plate_hole", CUT["hole"], 1.42, 5, "")],
    "_dive": [("plate_dive", CUT["fall"] - 0.02, 1.10, 5, ""), ("blackbar", 5.93, 0.06, 5, "")],
    "_slash": [("slash_plate", CUT["slash"], 0.92, 5, ""), ("space", 6.90, 0.30, 5, "offset = Vector3(0.0, 0.0, -7.0)"), ("embers", 6.90, 0.55, 5, ""),
               ("lens", 6.92, 0.50, 4, 'bone = &"Head"'), ("plate_torn", 7.08, 0.24, 5, ""),
               ("scar", CUT["arena"] - 0.05, 3.2, 6, "offset = Vector3(-1.7, 1.7, 1.0)"),
               ("silhouette", 7.12, LANDS + 0.2 - 7.12, 5, ""), ("cane_red", 7.78, LANDS + 0.1 - 7.78, 7, ""), ("glass_face", 6.90, 0.27, 5, "")],
    "_blast": [("blast_plate", 0.0, 1.45, 5, "")],  # starts with hit 2 itself (scope 2), not with the opening
    "_void": [("void", 0.0, CUT["arena"] - V, 5, ""), ("plate_cast", 0.0, 0.98, 5, ""), ("tendrils", 0.05, 0.9, 5, "offset = Vector3(0.1, 0, -1.5)"), ("embers", 0.0, 0.98, 5, "")],
}


def cane_pink():
    """The pink light along the cane in the thrust shot: the red one of the end, thinner, magenta and at full strength at once."""
    t = (P / "welt_ult_cane_red_look.tres").read_text().replace("red_", "pink_").replace("cane_red", "cane_pink").replace("brightness = 0.6\n", "brightness = 0.4\n")
    t = re.sub(r"(size_(?:start|end)) = 0\.36", r"\1 = 0.2", re.sub(r"(size_(?:start|end)) = 0\.13", r"\1 = 0.08", t))
    t = re.sub(r"color = Color\(1\.0, 0\.0, [\d.]+, 1\.0\)", "color = Color(1.0, 0.0, 0.62, 1.0)", t)
    t = re.sub(r"color = Color\(1\.0, 0\.12, [\d.]+, 1\.0\)", "color = Color(1.0, 0.2, 0.75, 1.0)", t)
    (P / "welt_ult_cane_pink_look.tres").write_text(re.sub(r"\nlife = [\d.]+", "\nlife = 0.9", re.sub(r"\npeak = [\d.]+", "\npeak = 0.03", t)))


def schedules():
    for name, entries in SCHEDULES.items():
        path = P / f"fx_schedules/welt_ultimate{name}.tres"
        scenes = list(dict.fromkeys(e[0] for e in entries))
        out = '[gd_resource type="Resource" script_class="FxSchedule" format=3]\n\n[ext_resource type="Script" path="res://game/content_types/fx_schedule.gd" id="schedule"]\n[ext_resource type="Script" path="res://game/content_types/fx_schedule_entry.gd" id="entry"]\n'
        out += "".join(f'[ext_resource type="PackedScene" path="{FX % s}" id="{s}"]\n' for s in scenes)
        if name == "_void":
            out += '[ext_resource type="Resource" path="res://content/presentation/backdrops/welt_ultimate_void.tres" id="backdrop"]\n'
        for i, (s, at, secs, attach, extra) in enumerate(entries):
            out += f'\n[sub_resource type="Resource" id="e{i}"]\nscript = ExtResource("entry")\nscene = ExtResource("{s}")\nstart = {at:.3f}\nseconds = {secs:.3f}\nattach = {attach}\n' + (extra + "\n" if extra else "")
        out += f'\n[resource]\nscript = ExtResource("schedule")\nentries = Array[ExtResource("entry")]([{", ".join(f"SubResource({chr(34)}e{i}{chr(34)})" for i in range(len(entries)))}])\n'
        if name == "_void":
            out += 'backdrop = ExtResource("backdrop")\n'
        path.write_text(out)


# --- backdrop: key -> seconds after the low camera's cut -------------------------------------------------------------
BACK = {"k0": 0, "k1": 0.12, "k2": 0.3, "k3": 0.55, "k4": 0.62, "k5": 0.96, "k6": 0.96, "k7": 1.1, "k8": 1.25, "k9": 2.2, "k10": 2.5, "k11": 4.42,
        "k12": 4.42, "k13": CUT["arena"] - V}


def backdrop():
    path = P / "backdrops/welt_ultimate_void.tres"
    t = path.read_text()
    t = re.sub(r'\[sub_resource type="Resource" id="(k1[4-8]|shade|end)"\]\n.*?\n\n(?=\[)', "", t, flags=re.S)
    for k, at in BACK.items():
        t = re.sub(r'(id="%s"\]\nscript = ExtResource\("key"\)\nat = )[\d.]+' % k, lambda m: m.group(1) + f"{at:.2f}", t)
    t = re.sub(r"\nend = [\d.]+", f"\nend = {CUT['arena'] - V:.2f}", t)
    t = re.sub(r"\nout_seconds = [\d.]+", "\nout_seconds = 0.04", t)
    t = re.sub(r"\nkeys = .*", "\nkeys = Array[ExtResource(\"key\")]([" + ", ".join(f'SubResource("{k}")' for k in BACK) + "])", t)
    path.write_text(t)


# --- timeline: (game second, kind, scope, extra lines). Scope 0 = the opening, 3 = from hit 1, 1 = both hits, 2 = from hit 2 ----
def path_lines(at, points):
    return "path = PackedStringArray(" + ", ".join(f'"{round((s - at) * 60)} {w}"' for s, w in points) + ")"


NEAR = "toward 6.4"
CUES = [
    (0.0, "charge", 0, ""), (0.0, "takeover", 0, ""), (0.0, "clip", 0, 'name = &"imported/Ani_Skill03_Ready"'),
    (0.0, "fx_schedule", 0, 'name = &"welt_ultimate"'), (0.0, "fx_schedule", 0, 'name = &"welt_ultimate_cane"'),
    (0.0, "fx_schedule", 0, 'name = &"welt_ultimate_hole"'), (0.0, "fx_schedule", 0, 'name = &"welt_ultimate_dive"'),
    (0.0, "fx_schedule", 0, 'name = &"welt_ultimate_slash"'),
    (0.08, "banner", 0, 'name = &"in"'),
    (CUT["side"], "banner", 0, 'name = &"out"'),
    (1.0, "path", 0, "who = 1\n" + path_lines(1.0, [(1.05, "toward 8.8 cut"), (3.38, "toward 8.8"), (3.40, "home cut")])),
    (6.85, "path", 3, "who = 1\n" + path_lines(6.85, [(6.88, NEAR + " cut"), (HIT2, NEAR), (HIT2 + 0.3, "up 0.5 toward 5.8 out"), (HIT2 + 0.8, "toward 5.7 fall"),
        (HIT2 + 1.0, "toward 5.7"), (HIT2 + 1.02, "home cut")])),
    (1.18, "clip", 0, 'name = &"imported/Ani_Skill03_Ready"'),
    (CUT["side"] - 0.05, "camera_move", 0, 'name = &"welt_ult_wide"'),
    (2.30, "clip", 0, 'name = &"imported/Ani_Skill03"\namount = 1.5'), (2.69, "clip", 0, 'name = &"imported/Ani_Skill03"\namount = 0.12'),
    (3.22, "clip", 0, 'name = &"imported/Ani_Skill03"\namount = 1.4'),
    (2.35, "swing", 0, ""), (V - 0.02, "camera_move", 0, 'name = &"welt_ult_low"'), (V, "fx_schedule", 0, 'name = &"welt_ultimate_void"'),
    (CUT["hole"] - 0.02, "camera_move", 0, 'name = &"welt_ult_hole"'),
    (CUT["slash"] - 0.02, "camera_move", 3, 'name = &"welt_ult_slash"'),
    (6.70, "clip", 3, 'name = &"imported/Ani_Skill03_End"'), (CUT["face"], "camera_move", 3, 'name = &"welt_ult_face"'),
    (HIT1, "number", 1, ""), (HIT1, "hitstop", 3, "frames = 3"), (HIT1, "flash", 1, "amount = 0.6"),
    (HIT2, "fx_schedule", 2, 'name = &"welt_ultimate_blast"'), (HIT2, "hitstop", 2, "frames = 6"), (HIT2, "react", 2, 'name = &"launch"'), (HIT2 + 1.0, "react", 2, 'name = &"get_up"'), (HIT2, "jolt", 2, "amount = 1.5\nframes = 16"),
    (HIT2 + END_HOME, "return", 2, ""), (HIT2 + END_HOME, "camera_shot", 2, 'name = &"idle"'),
]
BEATS = [("card", 0, CUT["side"]), ("gather", CUT["side"], V), ("surge", V, CUT["hole"]), ("hole", CUT["hole"], CUT["slash"]), ("slash", CUT["slash"], CUT["face"]),
         ("vision", CUT["face"], CUT["arena"]), ("scar", CUT["arena"], 8.9), ("release", 8.9, HIT2), ("impact", HIT2, HIT2 + END_HOME), ("return", HIT2 + END_HOME, HIT2 + 1.6)]
COLORS = ["0.6, 0.35, 0.8", "0.7, 0.3, 0.7", "0.9, 0.25, 0.25", "0.5, 0.2, 0.7", "0.9, 0.3, 0.6", "0.8, 0.8, 0.9", "0.6, 0.15, 0.2", "0.9, 0.8, 0.3", "0.9, 0.8, 0.3", "0.4, 0.5, 0.6"]


def timeline(sounds):
    f = lambda s: round(s * 60)
    out = '[gd_resource type="Resource" script_class="MoveTimeline" format=3]\n\n[ext_resource type="Script" path="res://game/content_types/move_timeline.gd" id="1"]\n[ext_resource type="Script" path="res://game/content_types/timeline_beat.gd" id="2"]\n[ext_resource type="Script" path="res://game/content_types/timeline_cue.gd" id="3"]\n\n'
    for i, (n, a, b) in enumerate(BEATS):
        out += f'[sub_resource type="Resource" id="beat_{i}"]\nscript = ExtResource("2")\nname = &"{n}"\nstart_frame = {f(a)}\nend_frame = {f(b)}\ncolor = Color({COLORS[i]}, 1)\n\n'
    cues = CUES + sounds
    for i, (s, kind, scope, extra) in enumerate(cues):
        base = f(HIT2) if scope == 2 else f(HIT1)
        out += f'[sub_resource type="Resource" id="cue_{i}"]\nscript = ExtResource("3")\nframe = {f(s) - base}\nkind = &"{kind}"\nscope = {scope}\n{extra}\n\n'.replace("\n\n\n", "\n\n")
    ref = lambda n, c: ", ".join(f'SubResource("{n}_{i}")' for i in range(c))
    out += f'[resource]\nscript = ExtResource("1")\nid = &"welt_ultimate"\nfps = 60\ncontact_frame = {f(HIT1)}\nfallback_hit_gap_frames = {f(HIT2) - f(HIT1)}\nhits_in_turn = true\nhits_in_rounds = true\nno_impact_drawing = true\n'
    out += f'beats = Array[ExtResource("2")]([{ref("beat", len(BEATS))}])\ncues = Array[ExtResource("3")]([{ref("cue", len(cues))}])\n'
    (P / "timelines/welt_ultimate.tres").write_text(out)


# The recorded `welt_ult_cast` (the swing cue) has its own loud moments at 4.8 s and 6.8 s: started at 2.35 they fall on
# the light behind him and on the blast.
SOUNDS = [(at, "sfx", scope, f'name = &"{name}"') for at, scope, name in [(0.05, 0, "welt_ult_open"), (1.30, 0, "welt_ult_cane"),
    (HIT1, 3, "welt_ult_close"), (CUT["slash"], 3, "welt_ult_cut"), (8.55, 3, "welt_ult_snap"), (HIT2, 2, "welt_ult_blast")]]

if __name__ == "__main__":
    cameras()
    cane_pink()
    schedules()
    backdrop()
    timeline(SOUNDS)
