"""Writes the data of Mash's basic and light from ONE list of moments: join files, body weight, timelines, cameras, effects, shield holds.
Frames count from the start of the move, 30 a second. Two clocks: the BODY's (parts, weight, steer, path, contact) stops in a freeze; the
FILM's (camera, fx starts, cues after a hit) runs on, so those are written later by every freeze before them: basic 7, light 5 and then 4.
`at` of a ready-made effect counts 60 a second.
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
    "drawn_far": ((0.3, -0.22, -0.6), 126, 8, 140),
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

BASIC_END = 71
BASIC = {
    "id": "mash_basic", "contact": 52, "gap": 9, "clip": "Mash_Basic_ShieldStrike",
    "beats": [("ready", 0, 4), ("run", 4, 15), ("pounce", 15, 28), ("gather", 28, 36), ("wait", 36, 48), ("strike", 48, 53), ("hold", 53, 60), ("vanish", 60, 62), ("ready", 62, BASIC_END)],
    "parts": [
        {"clip": IDLE, "to": 0.05, "blend": 0.083},
        {"clip": RUN, "from": 0.021, "to": 0.42, "speed": 1.28, "blend": 0.1},
        {"clip": RUN, "from": 0.444, "to": 0.6, "speed": 0.52, "at_home": True, "blend": 0.117},
        {"clip": LOW, "from": 0.45, "to": 0.575, "speed": 0.5, "blend": 0},
        {"clip": LOW, "from": 0.56, "to": 0.66, "speed": 0.3, "planned_speed": 0.3, "blend": 0.05},
        {"clip": DASH, "from": 0.03, "to": 0.15, "speed": 1.0, "blend": 0},
        {"clip": DASH, "from": 0.155, "to": 0.26, "speed": 0.5, "planned_speed": 0.5, "blend": 0.1},
        {"clip": IDLE, "to": 0.3},
    ],
    # seconds: hips (x, y, z in metres), then turns in degrees (x forward, y to her left) of hips, spine, chest, head
    "weight": [
        (0.0, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "linear"),
        (0.42, (0, -0.07, 0), (0, 0), (12, 0), (6, 0), (-15, 0), "inout"),
        (0.66, (0, 0.05, 0), (0, 0), (-10, -8), (-6, -8), (12, 14), "inout"),
        (0.88, (0, 0, 0), (0, 0), (9, 0), (6, 0), (-12, 0), "inout"),
        (1.0, (0, -0.17, 0.06), (6, -6), (12, -4), (6, -4), (-16, 10), "out"),
        (1.22, (0, -0.07, -0.05), (0, -18), (4, -12), (2, -12), (-6, 34), "inout"),
        (1.52, (0, -0.16, -0.16), (0, -30), (8, -17), (5, -17), (-11, 54), "inout"),
        (1.6, (0, -0.17, -0.17), (0, -31), (9, -18), (5, -18), (-12, 56), "linear"),
        (1.733, (0, -0.05, 0.14), (0, 18), (3, 10), (2, 12), (-5, -30), "in"),
        (1.82, (0, -0.1, 0.18), (0, 24), (7, 12), (4, 14), (-11, -38), "out"),
        (2.0, (0, -0.03, 0.0), (0, 4), (1, 2), (0, 2), (-1, -6), "inout"),
        (2.03, (0, -0.13, 0.05), (0, 6), (12, 3), (6, 3), (-14, -8), "inout"),
        (2.3, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "inout"),
    ],
    "steer": (1, ["4 carry", "22 carry linear", "32 drawn out", "45 drawn_far in_out", "47 drawn_far linear", "49 through in", "51 slam linear", "53 slam_press out", "55 slam_press linear", "59 guard in_out", "61 guard linear", "69 free in_out"]),
    "path": (4, ["for 11.5", "10 toward 4.4", "16 toward 7.4 up 0.9 rise", "24 toward 9.75 fall", "30 toward 9.95 out", "42 toward 9.76 in_out", "45 toward 9.78 linear", "48 toward 10.72 in", "50 toward 10.85 out", "53 toward 10.85", "56 toward 10.6 in_out", "57 home cut"]),
    # frame, back, side, height, look_height, look_ahead, fov, ease, roll in degrees (all from her body, wherever it is)
    "camera": [
        (10, -0.3, 3.5, 1.25, 0.95, 0.6, 44, IN_OUT), (20, -0.9, 3.75, 0.8, 0.55, 0.7, 45, OUT), (28, -1.3, 3.7, 1.2, 0.95, 0.75, 42, IN_OUT), (36, -2.1, 3.4, 1.15, 0.95, 0.75, 41, OUT),
        (48, -2.3, 3.05, 1.12, 0.95, 0.75, 40, LINEAR), (52, -2.45, 3.1, 1.1, 1.0, 0.85, 41, LINEAR), (53, -2.4, 2.5, 1.02, 1.24, 0.9, 40, LINEAR, 3.5),
        (55, -2.42, 2.85, 1.08, 0.88, 0.9, 40, LINEAR, -1.8), (58, -2.42, 2.8, 1.1, 1.05, 0.9, 40, OUT, 0.6), (61, -2.42, 2.76, 1.1, 1.0, 0.92, 40, LINEAR),
        (67, -2.5, 3.35, 1.15, 1.0, 1.1, 41, OUT)],
    "cues": [
        (0, "face", MOVE, {"name": "focused", "look": "target"}),
        (31, "look", MOVE, {"name": "", "frames": 11}),
        (7, "sfx", MOVE, {"name": "mash_step"}), (12, "sfx", MOVE, {"name": "mash_step"}), (17, "sfx", MOVE, {"name": "mash_step"}),
        (28, "sfx", MOVE, {"name": "mash_plant"}),
        (28, "shake", MOVE, {"tier": "light", "amount": 0.6}),
        (28, "gust", MOVE, {"name": "toward", "amount": 0.35, "who": SHE, "frames": 8}),
        (-10, "react", FIRST, {"name": "brace"}),
        (48, "sfx", MOVE, {"name": "swing_heavy"}), (50, "sfx", MOVE, {"name": "mash_vo_basic"}),
        (0, "number", EACH, {}), (0, "sfx", EACH, {}), (0, "flash", EACH, {"amount": 0.3}),
        (0, "react", FIRST, {"name": "heavy"}), (1, "hitstop", FIRST, {"tier": "heavy", "frames": 7}), (0, "shake", FIRST, {"tier": "heavy", "amount": 1.4}),
        (0, "path", FIRST, {"path": ["1 away 0.14 spin 0.055", "5 away 0.26 spin 0.075 out", "10 away 0.4 spin 0.04 out", "14 away 0.4 spin 0 in_out", "22 home in_out"]}),
        (0, "gust", FIRST, {"name": "toward", "amount": 0.45, "who": SHE, "frames": 8}),
        (67, "hide", LAST, {"who": SHE}), (67, "camera_shot", FIRST, {"name": "idle"}), (69, "show", LAST, {"who": SHE}),
    ],
    "fx": [
        {"preset": "dust_puff", "size": "S", "at": "contact-48", "on": "hero"},
        {"preset": "spark_shower", "size": "S", "at": "contact", "most_frames": 20, "move": (0, -0.6, 0)},
        {"preset": "dust_puff", "size": "M", "at": "contact+16"},
        {"scene": "shield_ring", "start": 52, "frames": 8, "attach": 7, "offset": (0, 0.09, 0), "scale": 1.0},
    ],
}

FLURRY_END = 74  # the gap counts film frames: 10 of her own and the 5 of the first freeze
LIGHT = {
    "id": "mash_light", "contact": 43, "gap": 15, "clip": "Mash_Light_CombatTechnique",
    "beats": [("ready", 0, 4), ("run", 4, 12), ("pounce", 12, 22), ("gather", 22, 29), ("wait", 29, 39), ("strike", 39, 44), ("gather", 44, 55), ("strike", 55, 59), ("follow", 59, 64), ("hold", 64, 67), ("vanish", 67, 71), ("ready", 71, FLURRY_END)],
    "parts": [
        {"clip": IDLE, "to": 0.05, "blend": 0.083},
        {"clip": RUN, "from": 0.021, "to": 0.29, "speed": 1.3, "blend": 0.05},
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
        (0.4, (0, -0.05, 0), (0, 0), (10, 0), (5, 0), (-12, 0), "inout"),
        (0.72, (0, 0, 0), (0, 0), (4, 0), (3, 0), (-6, 0), "inout"),
        (0.88, (0, -0.12, 0.05), (4, -6), (9, -4), (5, -4), (-13, 10), "out"),
        (1.29, (0, -0.13, -0.12), (0, -24), (5, -14), (3, -14), (-6, 46), "inout"),
        (1.433, (0, 0.05, 0.14), (0, 6), (-10, 6), (-8, 6), (10, -14), "in"),
        (1.49, (0, 0.03, 0.16), (0, 8), (-9, 7), (-7, 7), (9, -16), "out"),
        (1.64, (0, 0.02, -0.12), (0, -36), (-7, -21), (-5, -21), (8, 62), "inout"),
        (1.733, (0, -0.07, 0.12), (0, 8), (6, 3), (3, 1), (-8, -4), "in"),
        (1.85, (0, -0.11, 0.19), (0, 22), (9, 10), (5, 10), (-12, -24), "out"),
        (2.0, (0, -0.03, 0.02), (0, 4), (2, 2), (1, 2), (-2, -5), "inout"),
        (2.03, (0, -0.13, 0.05), (0, 6), (12, 3), (6, 3), (-14, -8), "inout"),
        (2.27, (0, 0, 0), (0, 0), (0, 0), (0, 0), (0, 0), "inout"),
    ],
    "steer": (1, ["4 carry", "15 carry linear", "26 ram_back in_out", "38 ram_deep linear", "42 ram in", "44 ram linear", "46 over in_out", "48 far_back out", "50 side_on in", "51 swept linear", "54 swept_far out", "58 guard in_out", "61 guard linear", "67 free in_out"]),
    "path": (4, ["for 11.5", "8 toward 5.2", "13 toward 7.6 up 0.45 rise", "18 toward 9.1 fall", "24 toward 9.35 out", "35 toward 9.25", "39 toward 9.85 in", "41 toward 9.9 out", "45 toward 9.95", "49 toward 10.35 in", "51 toward 10.5 out", "56 toward 10.5", "57 home cut"]),
    "camera": [
        (9, -0.3, 3.5, 1.3, 0.95, 0.6, 44, IN_OUT), (22, -1.2, 3.9, 1.25, 0.95, 0.95, 43, LINEAR), (32, -1.6, 3.7, 1.2, 0.95, 0.95, 43, OUT),
        (43, -1.7, 3.5, 1.55, 1.0, 0.95, 43, LINEAR), (44, -1.68, 3.36, 1.55, 1.04, 0.95, 42, LINEAR), (47, -1.68, 3.4, 1.55, 0.98, 0.95, 42, LINEAR), (53, -1.5, 4.3, 1.35, 1.05, 0.9, 44, IN_OUT),
        (58, -1.75, 3.5, 1.15, 1.0, 0.95, 43, LINEAR), (59, -1.7, 3.25, 1.08, 1.22, 0.95, 42, LINEAR, 2.5), (61, -1.7, 3.35, 1.12, 0.9, 0.95, 42, LINEAR, -1.2),
        (64, -1.7, 3.5, 1.16, 1.05, 0.93, 42, OUT, 0.3), (69, -1.7, 3.75, 1.2, 1.0, 0.9, 43, OUT)],
    "cues": [
        (0, "face", MOVE, {"name": "focused", "look": "target"}),
        (24, "look", MOVE, {"name": "", "frames": 11}),
        (6, "sfx", MOVE, {"name": "mash_step"}), (10, "sfx", MOVE, {"name": "mash_step"}), (14, "sfx", MOVE, {"name": "mash_step"}),
        (22, "sfx", MOVE, {"name": "mash_plant"}),
        (22, "gust", MOVE, {"name": "toward", "amount": 0.35, "who": SHE, "frames": 8}),
        (-10, "react", FIRST, {"name": "brace"}),
        (40, "sfx", MOVE, {"name": "swing"}), (42, "sfx", MOVE, {"name": "mash_vo_light"}),
        (0, "number", EACH, {}), (0, "flash", EACH, {"amount": 0.3}),
        (43, "sfx", MOVE, {"name": "mash_shield_first"}), (0, "sfx", LAST, {}),
        (0, "react", FIRST, {"name": "light"}), (1, "hitstop", FIRST, {"tier": "light", "frames": 5}), (0, "shake", FIRST, {"tier": "light", "amount": 1.0}),
        (52, "sfx", MOVE, {"name": "swing_heavy"}), (54, "sfx", MOVE, {"name": "mash_vo_light_2"}), (49, "sfx", MOVE, {"name": "mash_step"}),
        (0, "react", LAST, {"name": "heavy"}), (1, "hitstop", LAST, {"tier": "heavy", "frames": 4}), (0, "shake", LAST, {"tier": "heavy", "amount": 1.3}),
        (0, "path", FIRST, {"path": ["1 away 0.08 spin 0.015", "4 away 0.12 spin 0.03 out", "10 away 0.12 spin 0.01", "11 away 0.3 spin 0.04", "15 away 0.54 spin 0.03 out", "19 away 0.57 spin 0 out", "26 home in_out"]}),
        (0, "gust", LAST, {"name": "toward", "amount": 0.5, "who": SHE, "frames": 8}),
        (61, "sfx", MOVE, {"name": "mash_guard_up"}),
        (69, "hide", LAST, {"who": SHE}), (69, "camera_shot", LAST, {"name": "idle"}), (71, "show", LAST, {"who": SHE}),
    ],
    "fx": [
        {"preset": "dust_puff", "size": "S", "at": "contact-42", "on": "hero"},
        {"preset": "spark_shower", "size": "S", "at": "contact", "most_frames": 14, "move": (0, -0.75, 0)},
        {"scene": "shield_ring_end", "start": 43, "frames": 7, "attach": 7, "offset": (-0.95, 0, 0), "scale": 0.6},
        {"scene": "sweep_arc", "start": 53.5, "frames": 10, "attach": 4, "bone": "Hips", "offset": (0, 0.4, 0), "scale": 0.9},
        {"preset": "spark_shower", "size": "M", "at": "contact+30", "most_frames": 20, "move": (0, -0.55, 0)},
        {"preset": "dust_puff", "size": "M", "at": "contact+40"},
        {"scene": "shield_ring", "start": 58, "frames": 8, "attach": 7, "offset": (0, 0.09, 0), "scale": 1.2},
        {"scene": "guard_pattern", "start": 61, "frames": 7.5, "attach": 4, "bone": "Chest", "offset": (0, -0.3, 0), "scale": 1.0},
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
    for i, (frame, back, side, height, look_height, ahead, fov, ease, *roll) in enumerate(m["camera"]):
        out.append('[sub_resource type="Resource" id="key_%d"]\nscript = ExtResource("2")\nframe = %d\nanchor = 0\nlook_at = 1\nback = %s\nside = %s\nheight = %s\nlook_height = %s\nlook_share = 0.0\nroll_degrees = %s\nfov = %s\npath = %d\nease = %d\neven_turn = true\nlook_ahead = %s\nsize_from = 1\nfollow = &"body"\n'
                   % (i, frame, back, side, height, look_height, roll[0] if roll else 0.0, float(fov), 1 if i == 0 else 0, ease, ahead))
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
