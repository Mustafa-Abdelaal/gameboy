"""Builds the Flame Reaver's sink and drop (move `flame_reaver_drop`) from one list of times.

    python3 pipeline/flame_reaver/skill05/build.py      (from the repo's root)

Writes the timeline, the two effect schedules, the camera move, the effect looks (fr_sink, fr_mark, fr_halo, fr_fall, fr_burst) with
their scenes, and the hit mark of the drop clip. Change a number here, never in the files it writes.
"""
import os
import re

MOVE = "flame_reaver_drop"
FPS = 30
BIG = 1.5          # how much bigger he is on screen than in the clip (model_scale 0.5 x body_scale 3)


def f(seconds):
    return round(seconds * FPS)


# --- The times, in seconds of the move -----------------------------------------------------------------------
TURN = 0.40        # clip Pre reaches its turn (clip second 0.40)
DIVE = 0.83        # clip second 0.538: from here the floor takes him
GONE = 1.60        # clip second 0.561: his horns are under the floor
MARK = 1.80        # the ring appears under the hero
AIM = 1.70         # hidden: he turns to the marked hero
LOOK_DOWN = 1.90   # cut to the hero
STAR = 2.40        # the star opens in the sky, cut to it
RISE = 2.20        # hidden: clip Attack starts, so the blend from under the floor up to the sky is never seen
SHOW = 2.63        # he hangs in the star
FALL = 3.37        # clip second 0.63: he starts to fall
HIT = 3.63         # clip second 0.89: he lands
HANG_PACE = 0.633 / (FALL - RISE)
TURN_PACE = 0.138 / (DIVE - TURN)
DIVE_PACE = 0.023 / (GONE - DIVE)
STAY = 1.75        # after the blow: he has floated home (clip second 2.6)
LANDS_AT = 0.89    # second of the drop clip

# his hips hang at (0, 12.75, 5.85), from his own place
STAR_AT = (0, 15.2, -8.1)               # from the marked hero: behind him in the picture of the camera on the floor, so he is dark against it
SANK = -1.45 * BIG                     # the clip leans this far back while he dives

HOT, MID, DEEP, BLACK = "Color(0.88, 0.68, 1, 1)", "Color(0.54, 0.06, 1, 1)", "Color(0.22, 0.02, 0.44, 1)", "Color(0.012, 0.004, 0.03, 1)"
WHITE = "Color(1, 1, 1, 1)"

BEATS = [("sink", 0, GONE, (0.35, 0.5, 0.9)), ("mark", GONE, STAR, (0.6, 0.35, 0.8)), ("hang", STAR, FALL, (0.2, 0.75, 0.85)),
         ("fall", FALL, HIT, (1, 0.95, 0.5)), ("reaction", HIT, HIT + 1.0, (0.85, 0.3, 0.3)), ("return", HIT + 1.0, HIT + STAY, (0.35, 0.75, 0.4))]

OPENING, EACH_HIT, LAST_HIT = 0, 1, 2
TARGET, ACTOR = 0, 1
PRE, ATTACK = "imported/Ani_Skill05_Pre", "imported/Ani_Skill05_Attack"
# (second, kind, scope, fields). A second counts from the start of the move, and from the blow for the two hit scopes.
CUES = [
    (0, "clip", OPENING, {"name": PRE}),
    (0, "fx_schedule", OPENING, {"name": MOVE + "_sink"}),
    (0, "camera_move", OPENING, {"name": MOVE}),
    (0, "dim", OPENING, {"amount": 0.45, "path": ["in 14", "hold 34", "out 10"]}),
    (0.30, "swing", OPENING, {}),
    (0.30, "light", OPENING, {"name": "violet", "amount": 0.8, "place": ACTOR, "path": ["in 12", "hold 22", "out 12"]}),
    (TURN, "clip", OPENING, {"name": PRE, "amount": round(TURN_PACE, 3)}),
    (DIVE, "clip", OPENING, {"name": PRE, "amount": round(DIVE_PACE, 4)}),
    (GONE, "hide", OPENING, {"who": ACTOR}),
    # Under the floor he turns to the marked hero, so the clip's own flight ends in front of that hero, near or far.
    (AIM, "path", OPENING, {"who": ACTOR, "path": ["for 11.5", "1 toward 0.3 cut", f"{f(HIT + 0.8 - AIM)} toward 0.3", f"{f(HIT + STAY - 0.05 - AIM)} home in_out"]}),
    (1.75, "dim", OPENING, {"amount": 0.6, "path": ["in 8", "hold 42", "out 9"]}),
    (RISE, "clip", OPENING, {"name": ATTACK, "amount": round(HANG_PACE, 3)}),
    (STAR, "sfx", OPENING, {"name": "fr_drop_fall"}),
    (SHOW, "show", OPENING, {"who": ACTOR}),
    (FALL, "clip", OPENING, {"name": ATTACK, "amount": 1.0}),
    (HIT - 0.2, "sfx", OPENING, {"name": "fr_hit_hour"}),  # his own deep boom: loudest 0.29 s after its start
    (HIT, "fx_schedule", OPENING, {"name": MOVE}),
    (HIT, "light", OPENING, {"name": "violet", "amount": 1.8, "place": 0, "path": ["in 2", "hold 9", "out 34"]}),
    (HIT, "jolt", OPENING, {"amount": 1.5, "frames": 27}),
    (0, "number", EACH_HIT, {}),
    (0, "sfx", EACH_HIT, {}),
    (0, "flash", EACH_HIT, {}),
    (0, "react", EACH_HIT, {"name": "heavy"}),
    (0, "gust", EACH_HIT, {"name": "away", "amount": 1.6, "frames": 16}),
    (0, "shake", EACH_HIT, {"tier": "heavy"}),
    (1 / FPS, "hitstop", LAST_HIT, {"tier": "heavy"}),
    (4 / FPS, "dim", LAST_HIT, {"amount": 0.45, "path": ["in 3", "hold 16", "out 30"]}),
    (STAY, "return", LAST_HIT, {}),
    (1.45, "camera_shot", LAST_HIT, {"name": "idle"}),
]

# (scene, start, seconds, attach, fields). Attach: 0 him, 1 the marked hero, 2 each hero, 4 a bone, 5 the camera.
EDGE = HIT - SHOW + 1.0  # his blade burns from the moment he hangs until he rises again
SINK_FX = [
    ("fr_sink", 0.05, 2.0, 0, {"upright": True, "offset": (0, 0, SANK)}),
    ("fr_mark", MARK, HIT - MARK + 0.05, 1, {"upright": True}),
    ("fr_omen", STAR, 0.75, 1, {"upright": True, "offset": STAR_AT, "scale": 1.9}),
    ("fr_halo", STAR + 0.1, HIT - STAR - 0.15, 1, {"upright": True, "offset": STAR_AT}),
    ("fr_fall", FALL - 0.12, HIT - FALL + 0.2, 4, {"upright": True, "bone": "Hips"}),
    ("fr_drop_edge", SHOW, EDGE, 4, {"upright": False, "bone": "WeaponA_01_JNT"}),
]
HIT_FX = [
    ("fr_burst", 0, 0.42, 1, {"upright": True}),
    ("fr_slam", 0, 1.75, 1, {"upright": True, "scale": 1.15}),
    ("fr_arcs", 0, 1.05, 1, {"upright": True}),
    ("fr_hit_dark", 0.12, 0.92, 2, {"upright": True}),
    ("fr_ash", 0.55, 1.4, 1, {"upright": True}),
]

# (second, anchor, look_at, back, side, height, look_height, look_share, fov, roll, ease). Anchor 0 him, 1 the marked hero.
# Two rows on one frame are a cut. Ease: 0 even, 2 fast then settles, 5 soft at both ends, 7 slow then rushes.
CAMERA = [
    # From his side: the clip walks him 2 m back, and straight from the front he would go through the teal glow behind him.
    (0, 0, 1, -2.6, -8.8, 1.5, 2.7, 0, 44, 0, 0),
    (TURN, 0, 1, -2.0, -8.6, 1.5, 2.6, 0, 43, 0, 5),
    (GONE, 0, 1, -0.6, -7.8, 2.2, 0.9, 0, 42, 0, 5),
    (LOOK_DOWN, 0, 1, -0.4, -7.6, 2.3, 0.6, 0, 42, 0, 0),
    (LOOK_DOWN, 1, 0, 6.4, 2.8, 4.8, 0.5, 0.06, 40, 0, 0),
    (STAR, 1, 0, 4.9, 1.2, 3.7, 0.7, 0.04, 36, 2, 0),
    (STAR, 1, 0, 6.4, 2.6, 0.55, 12.2, 0.5, 48, 3, 0),
    (FALL, 1, 0, 5.4, 1.2, 0.55, 12.4, 0.5, 33, 0, 2),
    (HIT, 1, 0, 6.8, 2.6, 1.1, 1.8, 0.12, 52, 0, 7),
    (HIT + 0.07, 1, 0, 6.0, 2.6, 0.9, 2.1, 0.12, 43, -5, 2),
    (HIT + 0.2, 1, 0, 6.5, 2.6, 1.1, 1.8, 0.12, 47, 2, 2),
    (HIT + 0.6, 1, 0, 8.4, 3.6, 2.2, 2.6, 0.12, 50, 0, 5),
    (HIT + 1.45, 1, 0, 9.4, 4.0, 2.9, 2.4, 0.3, 50, 0, 5),
]

# --- The effect looks: (name, shape, shader, material fields, layer fields) ---------------------------------------
QUAD, FLAT, CHUNKS, STREAKS, MESH = 0, 1, 4, 5, 10


def glow(a, b, intensity, falloff, **more):
    return dict(kind=0, color_a=a, color_b=b, intensity=intensity, falloff=falloff, **more)


def line(angle, intensity, width=0.02):
    return dict(kind=6, color_a=WHITE, color_b=MID, intensity=intensity, falloff=2.0, width=width, streak_angle=angle, view_push=0.8)


def pool(start, end, delay, life, grow, fade_in, fade_out):
    """The black pool with its turning violet arms and its thin bright edge, from one width to another."""
    when = dict(delay=delay, life=life, grow_power=grow, fade_in=fade_in, fade_out=fade_out)
    size = lambda k: dict(size_start=start * k, size_end=end * k)
    # the swirl's edge is at 0.95 of its sheet
    return [
        ("pool", MESH, "tex", dict(from_centre=True, noise_tex="t:cloud_noise", main_tex="t:cloud_noise", main_channel=6, color_dark=BLACK, color_mid=BLACK,
                                   color_hot=BLACK, opacity=0.97, additive=0.0, outer_fade=0.22, prio=0), dict(when, **size(0.5), y=0.04, mesh="disc_full")),
        ("swirl", FLAT, "disk", dict(color_hot=HOT, color_mid=MID, color_edge=DEEP, intensity=1.9, inner_radius=0.16, outer_radius=0.95, arms=3.0, twist=3.4,
                                     speed=-1.8, streak_sharpness=2.4, orbit_lines=0.0, orbit_strength=0.0, inner_edge_gain=0.3, uneven=0.4, prio=1), dict(when, **size(1.04), y=0.05)),
        ("edge", MESH, "tex", dict(from_centre=True, noise_tex="t:cloud_noise", main_tex="t:cloud_noise", main_channel=6, opacity=0.0, rim_width=0.05, rim_at=0.93,
                                   rim_color=HOT, rim_intensity=2.2, noise_st="Vector4(9, 1, 0, 0)", prio=2), dict(when, **size(0.51), y=0.06, mesh="disc_full")),
    ]


WIDE = 5.6
SINK = pool(0.5, WIDE, 0, GONE + 0.02, 5, 0.04, 0) + pool(WIDE, 0.2, GONE + 0.02, 0.34, 0.45, 0, 0.12) + [
    ("floor_dark", FLAT, "shade", dict(kind=0, billboard=False, color_a="Color(0.01, 0, 0.03, 1)", color_b=DEEP, falloff=1.2, prio=-1),
     dict(delay=0, life=1.95, size_start=5, size_end=9, grow_power=4, fade_in=0.15, fade_out=0.3, y=0.03)),
    ("gather", STREAKS, "streaks", dict(motion=0, radius_min=2.6, radius_max=4.6, end_radius=0.6, height_min=0.05, height_max=0.7, turns=0.35, stagger=0.7,
                                        size_min=0.02, size_max=0.06, color_a=HOT, color_b=MID, intensity=2.4, stretch=1.4, max_length=0.9),
     dict(delay=0.2, life=1.5, size_start=1, size_end=1, fade_in=0.1, fade_out=0.2, count=70, seed_value=4, y=0.05)),
    ("last_light", QUAD, "sprite", glow(WHITE, HOT, 1.6, 2.4, view_push=0.4, prio=6),
     dict(delay=GONE + 0.24, life=0.28, size_start=0.5, size_end=2.2, grow_power=3, fade_in=0.1, fade_out=0.7, y=0.15)),
    ("last_line", QUAD, "sprite", dict(line(0.0, 2.0), prio=7),
     dict(delay=GONE + 0.24, life=0.3, size_start=2.0, size_end=5.5, grow_power=3, fade_in=0.1, fade_out=0.6, y=0.15)),
]
LONG = HIT - MARK
RING = dict(from_centre=True, noise_tex="t:cloud_noise", main_tex="t:cloud_noise", main_channel=6, opacity=0.0, rim_color=HOT)
MARKED = [
    ("shadow", FLAT, "shade", dict(kind=0, billboard=False, color_a="Color(0.005, 0, 0.015, 1)", color_b="Color(0.06, 0.01, 0.13, 1)", falloff=0.9, prio=-1),
     dict(delay=0, life=LONG, size_start=1.2, size_end=6.4, grow_power=0.8, fade_in=0.12, fade_out=0.02, y=0.03)),
    ("ring_still", MESH, "tex", dict(RING, rim_width=0.035, rim_at=0.95, rim_intensity=1.8, noise_st="Vector4(9, 1, 0, 0)", prio=2),
     dict(delay=0, life=LONG, size_start=1.35, size_end=1.35, fade_in=0.1, fade_out=0.02, y=0.05, mesh="disc_full")),
    ("ring_closing", MESH, "tex", dict(RING, rim_width=0.03, rim_at=0.95, rim_intensity=2.6, noise_st="Vector4(7, 1, 0.3, 0)", prio=3),
     dict(delay=0, life=LONG, size_start=4.2, size_end=1.38, grow_power=1.3, fade_in=0.15, fade_out=0.02, y=0.06, mesh="disc_full")),
    ("swirl", FLAT, "disk", dict(color_hot=HOT, color_mid=MID, color_edge=DEEP, intensity=0.9, inner_radius=0.5, outer_radius=0.95, arms=4.0, twist=2.6, speed=-1.2,
                                 streak_sharpness=2.4, orbit_lines=0.0, orbit_strength=0.0, uneven=0.4, prio=1),
     dict(delay=0.1, life=LONG - 0.1, size_start=3.2, size_end=2.8, fade_in=0.25, fade_out=0.02, y=0.045)),
]
HANGING = HIT - STAR - 0.15
HALO = [("halo", QUAD, "sprite", glow(MID, DEEP, 0.9, 1.6, prio=-2), dict(delay=0, life=HANGING, size_start=7, size_end=15, grow_power=3, fade_in=0.2, fade_out=0.3))]
BURST = [
    ("light", QUAD, "sprite", glow(WHITE, MID, 1.5, 2.2, view_push=0.5, prio=6), dict(delay=0, life=0.42, size_start=8, size_end=13, grow_power=3, fade_in=0, fade_out=0.75, y=1.2)),
    ("line", QUAD, "sprite", dict(line(0.0, 2.6, 0.03), prio=7), dict(delay=0, life=0.42, size_start=12, size_end=20, grow_power=3, fade_in=0, fade_out=0.7, y=0.8)),
    ("line_up", QUAD, "sprite", dict(line(82.0, 2.0), prio=7), dict(delay=0, life=0.36, size_start=9, size_end=14, grow_power=3, fade_in=0, fade_out=0.7, y=1.2)),
]


def beam(name, squash, intensity, size, colour, prio):
    """Violet light along his blade: the bone lies at the grip and the blade runs along its z."""
    return (name, QUAD, "tex", dict(main_tex="t:cloud_noise", noise_tex="t:cloud_noise", face_camera=2, squash=squash, main_channel=6, color_dark=colour, color_mid=colour,
                                    color_hot=colour, additive=1.0, intensity=intensity, view_push=0.25, side_fade=0.5, inner_fade=0.4, outer_fade=0.4, prio=prio),
            dict(delay=0, life=EDGE, size_start=size, size_end=size, grow_power=1, fade_in=0.08, fade_out=0.3, rotation_degrees=(90, 0, 0), z=1.5))


BLADE = [beam("haze", 0.22, 0.6, 5.0, MID, 1), beam("flame", 0.07, 1.8, 4.9, HOT, 2)]


def arc(side, size, delay):
    """One broad burning crescent standing on the floor, open to the outside (Star Rail's two arcs around the pillar)."""
    turn = (0, 180, -90) if side < 0 else (0, 0, -90)
    when = dict(delay=delay, life=0.95, grow_power=4, fade_in=0.03, fade_out=0.45, rotation_degrees=turn, z=0.35, y=0.18 * size, mesh="horn")
    fire = dict(main_tex="t:streaks_fine", noise_tex="t:cloud_noise", main_channel=1, noise_st="Vector4(2, 1, 0, 0)")
    return [
        ("arc_fire", MESH, "tex", dict(fire, color_dark=MID, color_mid=MID, color_hot=HOT, hot_at=0.6, intensity=2.6, additive=0.5, gain=2.2, side_fade=0.06,
                                       dissolve_to=1.0, dissolve_start=0.45, prio=3), dict(when, size_start=size * 0.45, size_end=size)),
        ("arc_light", MESH, "tex", dict(fire, color_dark=HOT, color_mid=HOT, color_hot=WHITE, hot_at=0.5, intensity=2.2, additive=1.0, gain=1.6, side_fade=0.3,
                                        dissolve_to=1.0, dissolve_start=0.25, prio=4), dict(when, life=0.6, size_start=size * 0.43, size_end=size * 0.96)),
    ]


ARCS = arc(-1, 3.9, 0.03) + arc(1, 4.5, 0.05)
THROUGH = HIT - FALL + 0.2
FALLING = [
    ("flame", QUAD, "tex", dict(main_tex="t:flame_wave", noise_tex="t:cloud_noise", face_camera=2, squash=0.5, main_channel=6, color_dark=BLACK, color_mid=MID, color_hot=MID,
                                intensity=1.1, additive=0.4, taper=0.45, side_fade=1.0, noise_bite=1.0, noise_st="Vector4(1.8, 0.5, 0.3, 0)", noise_scroll="Vector2(0, -2.6)",
                                dissolve_to=1.0, dissolve_start=0.6, prio=2),
     dict(delay=0, life=THROUGH, size_start=5.0, size_end=9.0, grow_power=2, fade_in=0.2, fade_out=0.3, y=4.2)),
    ("line", QUAD, "sprite", dict(line(0.0, 2.4), prio=7), dict(delay=0, life=THROUGH, size_start=5, size_end=11, grow_power=2, fade_in=0.15, fade_out=0.4, y=0.4)),
    ("core", QUAD, "sprite", glow(WHITE, HOT, 1.4, 2.4, view_push=0.6, prio=6),
     dict(delay=0, life=THROUGH, size_start=0.6, size_end=1.6, grow_power=2, fade_in=0.2, fade_out=0.4, y=0.4)),
]


# --- Writing the files -----------------------------------------------------------------------------------------
def val(key, v):
    if isinstance(v, bool):
        return str(v).lower()
    if key == "path":
        return "PackedStringArray(%s)" % ", ".join(f'"{x}"' for x in v)
    if isinstance(v, tuple):
        return "Vector3(%s)" % ", ".join(str(round(x, 4)) for x in v)
    if isinstance(v, str) and not re.match(r"(Color|Vector|ExtResource|SubResource)", v):
        return f'&"{v}"'
    return str(round(v, 4)) if isinstance(v, float) else str(v)


def ext(kind, path, name):
    return f'[ext_resource type="{kind}" path="res://{path}" id="{name}"]\n'


def save(path, parts):
    with open(path, "w") as out:
        out.write("\n".join(parts))
    print("wrote", path)


def timeline(path):
    head = '[gd_resource type="Resource" script_class="MoveTimeline" format=3]\n'
    out = [head, "".join(ext("Script", f"game/content_types/{n}.gd", i) for i, n in enumerate(("move_timeline", "timeline_beat", "timeline_cue"), 1))]
    for i, (name, a, b, c) in enumerate(BEATS):
        out.append(f'[sub_resource type="Resource" id="beat_{i}"]\nscript = ExtResource("2")\nname = &"{name}"\nstart_frame = {f(a)}\nend_frame = {f(b)}\ncolor = Color({c[0]}, {c[1]}, {c[2]}, 1)\n')
    for i, (at, kind, scope, more) in enumerate(CUES):
        frame = f(at) - (f(HIT) if scope == OPENING else 0)
        out.append(f'[sub_resource type="Resource" id="cue_{i}"]\nscript = ExtResource("3")\nframe = {frame}\nkind = &"{kind}"\nscope = {scope}\n' + "".join(f"{k} = {val(k, v)}\n" for k, v in more.items()))
    subs = lambda word, n: ", ".join(f'SubResource("{word}_{i}")' for i in range(n))
    out.append(f'[resource]\nscript = ExtResource("1")\nid = &"{MOVE}"\nfps = {FPS}\ncontact_frame = {f(HIT)}\nfallback_hit_gap_frames = 1\none_clip = true\nhits_in_turn = true\nhits_in_rounds = true\n'
               f'beats = Array[ExtResource("2")]([{subs("beat", len(BEATS))}])\ncues = Array[ExtResource("3")]([{subs("cue", len(CUES))}])\n')
    save(path, out)


def schedule(path, rows):
    out = ['[gd_resource type="Resource" script_class="FxSchedule" format=3]\n',
           ext("Script", "game/content_types/fx_schedule.gd", "schedule") + ext("Script", "game/content_types/fx_schedule_entry.gd", "entry")
           + "".join(ext("PackedScene", f"assets/effects/flame_reaver/{n}.tscn", n) for n in dict.fromkeys(r[0] for r in rows))]
    for i, (name, start, seconds, attach, more) in enumerate(rows):
        out.append(f'[sub_resource type="Resource" id="e{i}"]\nscript = ExtResource("entry")\nscene = ExtResource("{name}")\nstart = {round(start, 3)}\nseconds = {round(seconds, 3)}\nattach = {attach}\n'
                   + "".join(f"{k} = {val(k, v)}\n" for k, v in more.items()))
    out.append('[resource]\nscript = ExtResource("schedule")\nentries = Array[ExtResource("entry")]([%s])\n' % ", ".join(f'SubResource("e{i}")' for i in range(len(rows))))
    save(path, out)


def camera(path):
    out = ['[gd_resource type="Resource" script_class="CameraMove" format=3]\n', ext("Script", "game/content_types/camera_move.gd", 1) + ext("Script", "game/content_types/camera_key.gd", 2)]
    names = ["anchor", "look_at", "back", "side", "height", "look_height", "look_share", "fov", "roll_degrees", "ease"]
    for i, row in enumerate(CAMERA):
        out.append(f'[sub_resource type="Resource" id="key_{i}"]\nscript = ExtResource("2")\nframe = {f(row[0])}\npath = 0\nsize_from = 0\n' + "".join(f"{k} = {v}\n" for k, v in zip(names, row[1:])))
    out.append(f'[resource]\nscript = ExtResource("1")\nfps = {FPS}\nholds_camera = true\nhides_tags = true\nnumbers_follow = true\nkeys = Array[ExtResource("2")]([%s])\n' % ", ".join(f'SubResource("key_{i}")' for i in range(len(CAMERA))))
    save(path, out)


SHADERS = {"tex": "gravity_fx_textured", "sprite": "gravity_fx_sprite", "shade": "gravity_fx_shade", "disk": "gravity_fx_disk", "streaks": "gravity_fx_streaks"}


def look(name, layers):
    used = {(s, "Shader", f"game/battle/{SHADERS[s]}.gdshader") for _, _, s, _, _ in layers}
    out = []
    for i, (label, shape, shader, mat, lay) in enumerate(layers):
        mat, lay = dict(mat), dict(lay)
        body = f'[sub_resource type="ShaderMaterial" id="m{i}"]\nrender_priority = {mat.pop("prio", 0)}\nshader = ExtResource("{shader}")\n'
        for k, v in mat.items():
            if isinstance(v, str) and v.startswith("t:"):
                used.add(("t_" + v[2:], "Texture2D", f"assets/effects/flame_reaver/{v[2:]}.png"))
                v = f'ExtResource("t_{v[2:]}")'
            body += f"shader_parameter/{k} = {val(k, v)}\n"
        if "mesh" in lay:
            used.add(("o_" + lay["mesh"], "Mesh", f"assets/effects/flame_reaver/{lay['mesh']}.obj"))
            lay["mesh"] = f'ExtResource("o_{lay["mesh"]}")'
        lay["offset"] = (0, lay.pop("y", 0), lay.pop("z", 0))
        out += [body, f'[sub_resource type="Resource" id="l{i}"]\nscript = ExtResource("layer")\nname = &"{label}"\nmaterial = SubResource("m{i}")\nshape = {shape}\n'
                + "".join(f"{k} = {val(k, v)}\n" for k, v in lay.items())]
    head = ['[gd_resource type="Resource" script_class="GravityFxLook" format=3]\n',
            ext("Script", "game/battle/gravity_fx_look.gd", "look") + ext("Script", "game/battle/gravity_fx_layer.gd", "layer") + "".join(ext(k, p, i) for i, k, p in sorted(used))]
    out.append('[resource]\nscript = ExtResource("look")\nlayers = Array[ExtResource("layer")]([%s])\n' % ", ".join(f'SubResource("l{i}")' for i in range(len(layers))))
    save(f"content/presentation/flame_reaver_fx/{name}.tres", head + out)
    node = "".join(w.capitalize() for w in name.split("_"))
    save(f"assets/effects/flame_reaver/{name}.tscn", ["[gd_scene load_steps=3 format=3]\n", ext("Script", "game/battle/gravity_fx.gd", 1) + ext("Resource", f"content/presentation/flame_reaver_fx/{name}.tres", 2),
                                                     f'[node name="{node}" type="Node3D"]\nscript = ExtResource("1")\nlook = ExtResource("2")\n'])


def hit_mark(path):
    text = open(path).read()
    row = f'"{ATTACK}": PackedFloat32Array({LANDS_AT})'
    if ATTACK in text:
        text = re.sub(rf'"{ATTACK}": PackedFloat32Array\(.*?\)', row, text)
    else:
        text = text.replace('\n"imported/Ani_Skill06C"', f'\n{row},\n"imported/Ani_Skill06C"')
    open(path, "w").write(text)


assert os.path.isdir("content/moves"), "run this from the repo's root"
timeline(f"content/presentation/timelines/{MOVE}.tres")
schedule(f"content/presentation/fx_schedules/{MOVE}_sink.tres", SINK_FX)
schedule(f"content/presentation/fx_schedules/{MOVE}.tres", HIT_FX)
camera(f"content/presentation/camera/moves/{MOVE}.tres")
look("fr_sink", SINK)
look("fr_mark", MARKED)
look("fr_fall", FALLING)
look("fr_halo", HALO)
look("fr_burst", BURST)
look("fr_arcs", ARCS)
look("fr_drop_edge", BLADE)
hit_mark("content/clip_marks/flame_reaver.tres")
