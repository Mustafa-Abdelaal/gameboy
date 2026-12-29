"""Writes the data of Mash's basic and light from ONE list of moments: join files, body weight, timelines, cameras, effects, shield holds.
Frames count from the start of the move, 30 a second. The freeze on a hit is not in them (it stops the clip too).
Only the `fx` starts run on through a freeze: after the light's first hit (2 frames) they are written 2 later.
  python3 pipeline/mash/basic_light/build.py
  then per clip: tools/anim/move.sh mash try <Name> --moment basic|light && tools/anim/move.sh mash keep <Name>
Shot table: shot-table.md beside this file. Animation and look, not gameplay."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SHOW = ROOT / "content/presentation"
RECIPES = ROOT / "pipeline/mash/recipes"
FPS = 30
MOVE, EACH, LAST, FIRST = 0, 1, 2, 3
SHE, ENEMY = 1, 0
LINEAR, IN_OUT, OUT = 0, 5, 2

IDLE = "imported/Shared_mydei_idle"
RUN = "imported/Shared_hsr_maid_FastRun"
LOW = "custom/HeavySlash"
DASH = "imported/Shared_ual2_Shield_Dash"
SWEEP = "imported/Shared_ual2_Sword_Dash"

# --- how she holds the shield. place: x to her right, y up from the shoulders, z to the enemy. yaw 0 = its face at the enemy, 90 = to her
# right. roll with yaw 90: 90 = long end behind her, 180 = up, 270 = at the enemy.
HOLDS = {
    "drawn": ((0.34, -0.26, -0.36), 100, 0, 112),
    "drawn_deep": ((0.3, -0.34, -0.5), 116, 6, 122),
    "through": ((0.46, -0.2, 0.12), 58, 0, 84),
    "slam": ((0.08, -0.1, 0.42), 16, -4, 40),
    "slam_press": ((0.06, -0.08, 0.5), 8, -10, 34),
    "ram_back": ((0.34, -0.3, -0.3), 92, 4, 262),
    "ram_deep": ((0.32, -0.36, -0.46), 96, 6, 256),
    "ram": ((0.24, -0.38, 0.42), 82, 0, 272),
    "over": ((0.36, 0.12, 0.0), 92, 0, 180),
    "far_back": ((0.42, -0.06, -0.34), 112, 0, 100),
    "side_on": ((0.52, -0.08, 0.16), 30, 0, 92),
    "swept": ((0.0, -0.04, 0.5), -52, 0, 96),
    "swept_far": ((-0.12, 0.02, 0.44), -74, 0, 106),
    "guard": ((0.1, -0.16, 0.4), 12, 0, 8),
}

BASIC_END = 69
BASIC = {
    "id": "mash_basic", "contact": 52, "gap": 9, "clip": "Mash_Basic_ShieldStrike",
    "beats": [("ready", 0, 4), ("run", 4, 15), ("pounce", 15, 28), ("gather", 28, 36), ("wait", 36, 47), ("strike", 47, 53), ("hold", 53, 62), ("vanish", 62, 64), ("ready", 64, BASIC_END)],
    "parts": [
        {"clip": IDLE, "to": 0.05, "blend": 0.083},
        {"clip": RUN, "from": 0.021, "to": 0.42, "speed": 1.28, "blend": 0.1},
        {"clip": RUN, "from": 0.444, "to": 0.6, "speed": 0.52, "at_home": True, "blend": 0.117},
        {"clip": LOW, "from": 0.45, "to": 0.575, "speed": 0.5, "blend": 0},
        {"clip": LOW, "from": 0.56, "to": 0.65, "speed": 0.3, "planned_speed": 0.3, "blend": 0.05},
        {"clip": DASH, "from": 0.02, "to": 0.15, "speed": 0.8, "planned_speed": 0.8, "blend": 0},
        {"clip": DASH, "from": 0.155, "to": 0.32, "speed": 0.5, "planned_speed": 0.5, "blend": 0.067},
        {"clip": IDLE, "to": 0.18},
    ],
    # seconds: hips (x, y, z in metres), then turns in degrees (x forward, y to her left) of hips, spine, chest, head
    "weight": [
        (0.0, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "linear"),
        (0.5, (0, -0.02, 0), (0, 0), (6, 0), (4, 0), (-8, 0), "inout"),
        (0.88, (0, 0, 0), (0, 0), (2, 0), (2, 0), (-4, 0), "inout"),
        (1.02, (0, -0.1, 0.05), (4, -6), (8, -4), (4, -4), (-10, 10), "out"),
        (1.22, (0, -0.06, -0.03), (0, -16), (4, -10), (2, -10), (-6, 30), "inout"),
        (1.55, (0, -0.13, -0.1), (0, -24), (6, -13), (4, -13), (-8, 42), "inout"),
        (1.65, (0, -0.12, 0.02), (0, 4), (8, -10), (4, -14), (-10, 16), "in"),
        (1.733, (0, -0.05, 0.1), (0, 16), (2, 8), (1, 10), (-4, -26), "in"),
        (1.85, (0, -0.09, 0.13), (0, 20), (5, 10), (2, 12), (-7, -32), "out"),
        (2.05, (0, -0.08, 0.12), (0, 18), (4, 9), (2, 11), (-6, -30), "inout"),
        (2.12, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "inout"),
    ],
    "steer": (1, ["4 carry", "22 carry linear", "33 drawn out", "45 drawn_deep linear", "48 through in", "51 slam linear", "54 slam_press out", "60 slam_press linear", "61 free cut"]),
    "path": (4, ["for 11.5", "11 toward 4.4", "17 toward 7.4 up 0.65 rise", "24 toward 9.75 fall", "30 toward 9.95 out", "43 toward 9.9", "48 toward 10.65 in", "50 toward 10.8 out", "55 toward 10.8", "56 home cut"]),
    # frame, back, side, height, look_height, look_ahead, fov, ease (all from her body, wherever it is)
    "camera": [
        (10, -0.3, 3.5, 1.25, 0.95, 0.6, 44, IN_OUT), (26, -1.2, 3.7, 1.2, 0.95, 0.75, 42, LINEAR), (36, -2.1, 3.4, 1.15, 0.95, 0.75, 41, OUT),
        (47, -2.3, 3.15, 1.12, 0.95, 0.75, 41, LINEAR), (52, -2.45, 3.0, 1.1, 1.0, 0.85, 41, LINEAR), (53, -2.4, 2.92, 1.1, 1.04, 0.85, 40, LINEAR),
        (57, -2.5, 3.2, 1.15, 1.0, 1.05, 41, OUT), (62, -2.5, 3.3, 1.15, 1.0, 1.1, 41, LINEAR)],
    "cues": [
        (0, "face", MOVE, {"name": "focused", "look": "target"}),
        (31, "look", MOVE, {"name": "", "frames": 11}),
        (28, "sfx", MOVE, {"name": "mash_plant"}),
        (28, "gust", MOVE, {"name": "toward", "amount": 0.35, "who": SHE, "frames": 8}),
        (-10, "react", FIRST, {"name": "brace"}),
        (48, "sfx", MOVE, {"name": "swing_heavy"}), (50, "sfx", MOVE, {"name": "mash_vo_basic"}),
        (0, "number", EACH, {}), (0, "sfx", EACH, {}), (0, "flash", EACH, {"amount": 0.3}),
        (0, "react", FIRST, {"name": "light"}), (1, "hitstop", FIRST, {"tier": "heavy", "frames": 4}), (0, "shake", FIRST, {"tier": "light", "amount": 1.8}),
        (0, "path", FIRST, {"path": ["1 away 0.15", "5 away 0.38 out", "9 away 0.4 out", "16 home in_out"]}),
        (0, "gust", FIRST, {"name": "toward", "amount": 0.45, "who": SHE, "frames": 8}),
        (62, "hide", LAST, {"who": SHE}), (62, "camera_shot", FIRST, {"name": "idle"}), (66, "show", LAST, {"who": SHE}),
    ],
    "fx": [
        {"preset": "dust_puff", "size": "S", "at": "contact-23", "on": "hero"},
        {"preset": "spark_shower", "size": "S", "at": "contact", "most_frames": 20, "move": (0, -0.6, 0)},
        {"preset": "dust_puff", "size": "M", "at": "contact+3"},
        {"scene": "shield_ring", "start": 52, "frames": 8, "attach": 7, "offset": (0, 0.09, 0), "scale": 1.0},
    ],
}

FLURRY_END = 71
LIGHT = {
    "id": "mash_light", "contact": 45, "gap": 10, "clip": "Mash_Light_CombatTechnique",
    "beats": [("ready", 0, 4), ("run", 4, 14), ("pounce", 14, 24), ("gather", 24, 31), ("wait", 31, 41), ("strike", 41, 46), ("gather", 46, 52), ("strike", 52, 56), ("follow", 56, 60), ("hold", 60, 66), ("vanish", 66, 68), ("ready", 68, FLURRY_END)],
    "parts": [
        {"clip": IDLE, "to": 0.05, "blend": 0.083},
        {"clip": RUN, "from": 0.021, "to": 0.43, "speed": 1.28, "blend": 0},
        {"clip": RUN, "from": 0.444, "to": 0.6, "speed": 0.6, "at_home": True, "blend": 0.117},
        {"clip": LOW, "from": 0.45, "to": 0.575, "speed": 0.6, "blend": 0},
        {"clip": LOW, "from": 0.56, "to": 0.65, "speed": 0.3, "planned_speed": 0.3, "blend": 0.05},
        {"clip": DASH, "from": 0.02, "to": 0.15, "speed": 1.0, "blend": 0},
        {"clip": DASH, "from": 0.155, "to": 0.18, "speed": 0.5, "planned_speed": 0.5, "blend": 0.067},
        {"clip": SWEEP, "from": 0.0, "to": 0.03, "speed": 0.5, "planned_speed": 0.5, "blend": 0},
        {"clip": SWEEP, "from": 0.036, "to": 0.15, "speed": 1.0, "blend": 0},
        {"clip": SWEEP, "from": 0.155, "to": 0.2, "speed": 0.35, "planned_speed": 0.35, "blend": 0.167},
        {"clip": "imported/Shared_stock_Stock_Sword_And_Shield_Block_Idle", "from": 0.118, "to": 0.2, "speed": 1.0, "blend": 0.067},
        {"clip": IDLE, "to": 0.1},
    ],
    "weight": [
        (0.0, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "linear"),
        (0.8, (0, 0, 0), (0, 0), (4, 0), (3, 0), (-6, 0), "inout"),
        (0.95, (0, -0.09, 0.05), (4, -6), (8, -4), (4, -4), (-10, 10), "out"),
        (1.36, (0, -0.12, -0.1), (0, -20), (4, -12), (2, -12), (-4, 38), "inout"),
        (1.5, (0, 0.05, 0.14), (0, 6), (-10, 6), (-8, 6), (10, -14), "in"),
        (1.56, (0, 0.03, 0.16), (0, 8), (-9, 7), (-7, 7), (9, -16), "out"),
        (1.7, (0, 0.03, -0.06), (0, -26), (-4, -14), (-3, -14), (4, 42), "inout"),
        (1.8, (0, -0.06, 0.12), (0, 6), (6, 2), (3, 0), (-8, 0), "in"),
        (1.92, (0, -0.09, 0.16), (0, 14), (8, 6), (4, 6), (-10, -10), "out"),
        (2.1, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "inout"),
    ],
    "steer": (1, ["4 carry", "17 carry linear", "28 ram_back in_out", "40 ram_deep linear", "44 ram in", "46 ram linear", "48 over in_out", "50 far_back out", "52 side_on in", "53 swept linear", "57 swept_far out", "61 guard in_out", "62 guard linear", "63 free cut"]),
    "path": (4, ["for 11.5", "10 toward 5.0", "15 toward 7.4 up 0.42 rise", "20 toward 9.1 fall", "26 toward 9.35 out", "37 toward 9.3", "41 toward 9.85 in", "43 toward 9.9 out", "47 toward 9.95", "51 toward 10.35 in", "53 toward 10.5 out", "59 toward 10.5", "60 home cut"]),
    "camera": [
        (10, -0.3, 3.5, 1.3, 0.95, 0.6, 44, IN_OUT), (24, -1.2, 3.9, 1.25, 0.95, 0.95, 43, LINEAR), (34, -1.6, 3.7, 1.2, 0.95, 0.95, 43, OUT),
        (45, -1.7, 3.5, 1.55, 1.0, 0.95, 43, LINEAR), (46, -1.68, 3.42, 1.55, 1.02, 0.95, 42, LINEAR), (50, -1.5, 4.3, 1.35, 1.05, 0.9, 44, IN_OUT),
        (55, -1.75, 3.5, 1.15, 1.0, 0.95, 43, LINEAR), (56, -1.7, 3.35, 1.15, 1.06, 0.95, 42, LINEAR), (60, -1.7, 3.7, 1.2, 1.0, 0.9, 43, OUT), (66, -1.7, 3.75, 1.2, 1.0, 0.9, 43, LINEAR)],
    "cues": [
        (0, "face", MOVE, {"name": "focused", "look": "target"}),
        (26, "look", MOVE, {"name": "", "frames": 11}),
        (24, "sfx", MOVE, {"name": "mash_plant"}),
        (24, "gust", MOVE, {"name": "toward", "amount": 0.35, "who": SHE, "frames": 8}),
        (-10, "react", FIRST, {"name": "brace"}),
        (42, "sfx", MOVE, {"name": "swing"}), (44, "sfx", MOVE, {"name": "mash_vo_light"}),
        (0, "number", EACH, {}), (0, "flash", EACH, {"amount": 0.3}),
        (45, "sfx", MOVE, {"name": "mash_shield_first"}), (0, "sfx", LAST, {}),
        (0, "react", FIRST, {"name": "light"}), (1, "hitstop", FIRST, {"tier": "light", "frames": 2}), (0, "shake", FIRST, {"tier": "light", "amount": 1.0}),
        (51, "sfx", MOVE, {"name": "swing_heavy"}), (53, "sfx", MOVE, {"name": "mash_vo_light_2"}),
        (0, "react", LAST, {"name": "heavy"}), (1, "hitstop", LAST, {"tier": "heavy", "frames": 3}), (0, "shake", LAST, {"tier": "heavy", "amount": 1.3}),
        (0, "path", FIRST, {"path": ["1 away 0.08", "4 away 0.12 out", "10 away 0.12", "11 away 0.3", "15 away 0.54 out", "19 away 0.57 out", "26 home in_out"]}),
        (0, "gust", LAST, {"name": "toward", "amount": 0.5, "who": SHE, "frames": 8}),
        (58, "sfx", MOVE, {"name": "mash_guard_up"}),
        (66, "hide", LAST, {"who": SHE}), (66, "camera_shot", LAST, {"name": "idle"}), (70, "show", LAST, {"who": SHE}),
    ],
    "fx": [
        {"preset": "dust_puff", "size": "S", "at": "contact-20", "on": "hero"},
        {"preset": "spark_shower", "size": "S", "at": "contact", "most_frames": 14, "move": (0, -0.75, 0)},
        {"scene": "shield_ring_end", "start": 45, "frames": 7, "attach": 7, "offset": (-0.95, 0, 0), "scale": 0.6},
        {"scene": "sweep_arc", "start": 52.5, "frames": 9, "attach": 4, "bone": "Hips", "offset": (0, 0.4, 0), "scale": 0.9},
        {"preset": "spark_shower", "size": "M", "at": "contact+20", "most_frames": 20, "move": (0, -0.55, 0)},
        {"preset": "dust_puff", "size": "M", "at": "contact+23"},
        {"scene": "shield_ring", "start": 57, "frames": 8, "attach": 7, "offset": (0, 0.09, 0), "scale": 1.2},
        {"scene": "guard_pattern", "start": 58.5, "frames": 7.5, "attach": 4, "bone": "Chest", "offset": (0, -0.3, 0), "scale": 1.0},
    ],
}


def value(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return '&"%s"' % v
    if isinstance(v, list):
        return "PackedStringArray(%s)" % ", ".join('"%s"' % s for s in v)
    return str(v)


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    print("wrote", path.relative_to(ROOT))


def join_files(m):
    lines = ",\n".join("  " + json.dumps(p) for p in m["parts"])
    write(RECIPES / (m["clip"] + ".move.json"), '{"parts": [\n%s\n], "over": "%s_weight"}\n' % (lines, m["clip"]))
    keys = {"Hips_pos": []} | {n: [] for n in ("Hips", "Spine", "Chest", "Head")}
    rows = list(m["weight"])
    length = seconds(m["parts"])
    rows.append((length,) + ((0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "linear"))
    for t, pos, *turns, ease in rows:
        keys["Hips_pos"].append([t, *pos, ease])
        for name, (x, y) in zip(("Hips", "Spine", "Chest", "Head"), turns):
            keys[name].append([t, x, y, 0, ease])
    body = {"name": m["clip"] + "_weight", "about": "Laid over the finished move (written by pipeline/mash/basic_light/build.py): hips sink and wind back before the blow, then hips and shoulders turn through it.",
            "length": length, "loop": False, "hold_end": True, "interp": "eased", "base": "stance_relaxed", "keys": keys}
    write(RECIPES / (m["clip"] + "_weight.json"), json.dumps(body, indent=1).replace("\n    ", " ").replace("\n   ]", "]").replace("[ ", "[") + "\n")


def seconds(parts):
    t = 0.0
    for i, p in enumerate(parts):
        part = (p["to"] - p.get("from", 0.0)) / p.get("speed", 1.0)
        nxt = part + (p.get("blend", 0.15) if i < len(parts) - 1 else 0.0)
        print("   %-46s %.3f to %.3f (frame %.1f)" % (p["clip"], t, t + nxt, (t + nxt) * FPS))
        t += nxt
    return round(t, 3)


def timeline(m):
    out = ['[gd_resource type="Resource" script_class="MoveTimeline" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/move_timeline.gd" id="1"]',
           '[ext_resource type="Script" path="res://game/content_types/timeline_beat.gd" id="2"]', '[ext_resource type="Script" path="res://game/content_types/timeline_cue.gd" id="3"]\n']
    colours = ["0.35, 0.5, 0.9", "0.2, 0.75, 0.85", "1, 0.95, 0.5", "0.95, 0.6, 0.2", "0.85, 0.3, 0.3", "0.35, 0.75, 0.4"]
    for i, (name, a, b) in enumerate(m["beats"]):
        out.append('[sub_resource type="Resource" id="beat_%d"]\nscript = ExtResource("2")\nname = &"%s"\nstart_frame = %d\nend_frame = %d\ncolor = Color(%s, 1)\n' % (i, name, a, b, colours[i % len(colours)]))
    at_hit = {FIRST: m["contact"], LAST: m["contact"] + (m["gap"] if m["id"] == "mash_light" else 0)}
    cues = [(0, "fx_schedule", MOVE, {"name": m["id"]}), (0, "camera_move", MOVE, {"name": m["id"]}), (m["steer"][0], "steer", MOVE, {"who": SHE, "path": m["steer"][1]}),
            (m["path"][0], "path", MOVE, {"who": SHE, "path": m["path"][1]})] + m["cues"]
    for i, (frame, kind, scope, more) in enumerate(cues):
        late = kind in ("hide", "show", "camera_shot")  # written as frames of the move, counted from their own hit
        counted = frame - m["contact"] if scope == MOVE else frame - at_hit[scope] if late else frame
        lines = "".join("%s = %s\n" % (k, value(v)) for k, v in more.items())
        out.append('[sub_resource type="Resource" id="cue_%d"]\nscript = ExtResource("3")\nframe = %d\nkind = &"%s"\nscope = %d\n%s' % (i, counted, kind, scope, lines))
    subs = lambda word, n: ", ".join('SubResource("%s_%d")' % (word, i) for i in range(n))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"%s"\nfps = %d\ncontact_frame = %d\nfallback_hit_gap_frames = %d\none_clip = true\nbeats = Array[ExtResource("2")]([%s])\ncues = Array[ExtResource("3")]([%s])\n'
               % (m["id"], FPS, m["contact"], m["gap"], subs("beat", len(m["beats"])), subs("cue", len(cues))))
    write(SHOW / "timelines" / (m["id"] + ".tres"), "\n".join(out))


def camera(m):
    out = ['[gd_resource type="Resource" script_class="CameraMove" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/camera_move.gd" id="1"]',
           '[ext_resource type="Script" path="res://game/content_types/camera_key.gd" id="2"]\n']
    for i, (frame, back, side, height, look_height, ahead, fov, ease) in enumerate(m["camera"]):
        out.append('[sub_resource type="Resource" id="key_%d"]\nscript = ExtResource("2")\nframe = %d\nanchor = 0\nlook_at = 1\nback = %s\nside = %s\nheight = %s\nlook_height = %s\nlook_share = 0.0\nroll_degrees = 0.0\nfov = %s\npath = %d\nease = %d\neven_turn = true\nlook_ahead = %s\nsize_from = 1\nfollow = &"body"\n'
                   % (i, frame, back, side, height, look_height, float(fov), 1 if i == 0 else 0, ease, ahead))
    keys = ", ".join('SubResource("key_%d")' % i for i in range(len(m["camera"])))
    out.append('[resource]\nscript = ExtResource("1")\nid = &"%s"\nfps = %d\nfits_tall_targets = true\nkeys = Array[ExtResource("2")]([%s])\nreturn_shot = &""\nheroes_only = true\n' % (m["id"], FPS, keys))
    write(SHOW / "camera/moves" / (m["id"] + ".tres"), "\n".join(out))


def effects(m):
    scenes = sorted({e["scene"] for e in m["fx"] if "scene" in e})
    out = ['[gd_resource type="Resource" script_class="FxSchedule" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/fx_schedule.gd" id="schedule"]',
           '[ext_resource type="Script" path="res://game/content_types/fx_schedule_entry.gd" id="entry"]']
    out += ['[ext_resource type="PackedScene" path="res://assets/effects/mash/%s.tscn" id="%s"]' % (s, s) for s in scenes] + [""]
    for i, e in enumerate(m["fx"]):
        lines = ['[sub_resource type="Resource" id="e%d"]' % i, 'script = ExtResource("entry")']
        if "scene" in e:
            lines += ['scene = ExtResource("%s")' % e["scene"], "start = %.4f" % (e["start"] / FPS), "seconds = %.4f" % (e["frames"] / FPS), "attach = %d" % e["attach"],
                      "offset = Vector3(%s, %s, %s)" % e["offset"], "scale = %s" % e["scale"]]
            if "bone" in e:
                lines += ['bone = &"%s"' % e["bone"], "upright = true"]
            elif e["attach"] == 1:
                lines += ["face_enemies = false"]
        else:
            lines += ['preset = &"%s"' % e["preset"], 'palette = &"steel"', 'size = &"%s"' % e["size"], 'direction = &"auto"', 'at = "%s"' % e["at"], 'weight = &"light"']
            lines += ['on = &"%s"' % e["on"]] if "on" in e else []
            lines += ["offset = Vector3(%s, %s, %s)" % e["move"]] if "move" in e else []
            lines += ["most_frames = %d" % e["most_frames"]] if "most_frames" in e else []
        out.append("\n".join(lines) + "\n")
    out.append('[resource]\nscript = ExtResource("schedule")\nentries = Array[ExtResource("entry")]([%s])\n' % ", ".join('SubResource("e%d")' % i for i in range(len(m["fx"]))))
    write(SHOW / "fx_schedules" / (m["id"] + ".tres"), "\n".join(out))


def holds():
    """Adds or replaces only the holds above; the ones of her heavy and ultimate stay as they are."""
    path = SHOW / "weapon_holds/mash.tres"
    text = path.read_text()
    for name, (place, yaw, tilt, roll) in HOLDS.items():
        block = '[sub_resource type="Resource" id="%s"]\nscript = ExtResource("hold")\nplace = Vector3(%s, %s, %s)\nyaw = %s\ntilt = %s\nroll = %s\n\n' % (name, *place, float(yaw), float(tilt), float(roll))
        old = re.compile(r'\[sub_resource type="Resource" id="%s"\]\n.*?\n\n' % name, re.S)
        if old.search(text):
            text = old.sub(lambda _: block, text)
        else:
            text = text.replace("[resource]\n", block + "[resource]\n", 1)
            text = re.sub(r'(: SubResource\("\w+"\))\n\}\)', lambda f: '%s,\n&"%s": SubResource("%s")\n})' % (f.group(1), name, name), text, count=1)
    path.write_text(text)
    print("wrote", path.relative_to(ROOT))


for each in (BASIC, LIGHT):
    print(each["id"])
    join_files(each)
    timeline(each)
    camera(each)
    effects(each)
holds()
