"""Builds the Flame Reaver's sink and drop (move `flame_reaver_drop`) from one list of times.

    python3 pipeline/flame_reaver/skill05/build.py      (from the repo's root)

Writes the timeline, the two effect schedules, the camera move, the effect looks with their scenes, four shapes
(drop_arc_left, drop_arc_right, drop_spire, drop_slabs) and the hit mark of the drop clip. Change a number here, never in those files.
"""
import math
import os
import random
import re

MOVE = "flame_reaver_drop"
FPS = 30
BIG = 1.5          # how much bigger he is on screen than in the clip (model_scale 0.5 x body_scale 3)


def f(seconds):
    return round(seconds * FPS)


# --- The times, in seconds of the move -----------------------------------------------------------------------
TURN = 0.40        # clip Pre reaches its turn (clip second 0.40)
DIVE = 0.83        # clip second 0.538: from here the floor takes him
GONE = 1.45        # clip second 0.561: his horns are under the floor
MARK = 1.48        # the ring appears under the hero
AIM = 1.50         # hidden: he turns to the marked hero
LOOK_DOWN = 1.55   # cut to the hero
STAR = 2.15        # the star opens in the sky, cut to it
RISE = 1.95        # hidden: clip Attack starts, so the blend from under the floor up to the sky is never seen
SHOW = 2.36        # he hangs in the star
FALL = 3.05        # clip second 0.63: he starts to fall
HIT = 3.26         # clip second 0.89: he lands
CUT = HIT - 2 / FPS  # the low, close camera of the landing
CROUCH = 0.13      # after the blow: he is deep in his knees and holds that pose
HOLD = 0.40        # so long
HOLD_PACE = 0.1
HANG_PACE = 0.633 / (FALL - RISE)
FALL_PACE = 0.257 / (HIT - FALL)
TURN_PACE = 0.138 / (DIVE - TURN)
DIVE_PACE = 0.023 / (GONE - DIVE)
STAY = 1.75        # after the blow: he has floated home (clip second 2.6)
LANDS_AT = 0.89    # second of the drop clip
RISE_PACE = (2.6 - LANDS_AT - CROUCH - HOLD * HOLD_PACE) / (STAY - CROUCH - HOLD)

# his hips hang at (0, 12.75, 5.85), from his own place
STAR_AT = (0, 15.2, -8.1)               # from the marked hero: behind him in the picture of the camera on the floor, so he is dark against it
SANK = -1.45 * BIG                     # the clip leans this far back while he dives

HOT, MID, DEEP, BLACK = "Color(0.88, 0.68, 1, 1)", "Color(0.54, 0.06, 1, 1)", "Color(0.22, 0.02, 0.44, 1)", "Color(0.012, 0.004, 0.03, 1)"
WHITE = "Color(1, 1, 1, 1)"

BEATS = [("sink", 0, GONE, (0.35, 0.5, 0.9)), ("mark", GONE, STAR, (0.6, 0.35, 0.8)), ("hang", STAR, FALL, (0.2, 0.75, 0.85)),
         ("fall", FALL, HIT, (1, 0.95, 0.5)), ("reaction", HIT, HIT + 1.0, (0.85, 0.3, 0.3)), ("return", HIT + 1.0, HIT + STAY, (0.35, 0.75, 0.4))]

OPENING, EACH_HIT, LAST_HIT, FIRST_HIT = 0, 1, 2, 3  # every hero has a first hit; `marked_only` picks out the marked one
TARGET, ACTOR = 0, 1
PRE, ATTACK = "imported/Ani_Skill05_Pre", "imported/Ani_Skill05_Attack"
# (second, kind, scope, fields). A second counts from the start of the move, and from the blow for the two hit scopes.
CUES = [
    (0, "clip", OPENING, {"name": PRE}),
    (0, "fx_schedule", OPENING, {"name": MOVE + "_sink"}),
    (0, "camera_move", OPENING, {"name": MOVE}),
    (0, "dim", OPENING, {"amount": 0.45, "path": ["in 14", "hold 30", "out 10"]}),
    (0, "swing", OPENING, {}),  # his line starts at once, so its subtitle is gone when he lands
    (0.30, "light", OPENING, {"name": "violet", "amount": 0.8, "place": ACTOR, "path": ["in 12", "hold 18", "out 12"]}),
    (TURN, "clip", OPENING, {"name": PRE, "amount": round(TURN_PACE, 3)}),
    (DIVE, "clip", OPENING, {"name": PRE, "amount": round(DIVE_PACE, 4)}),
    (GONE, "hide", OPENING, {"who": ACTOR}),
    # Under the floor he turns to the marked hero, so the clip's own flight ends in front of that hero, near or far.
    (AIM, "path", OPENING, {"who": ACTOR, "path": ["for 11.5", "1 away 0.45 cut", f"{f(HIT + 0.8 - AIM)} away 0.45", f"{f(HIT + STAY - 0.05 - AIM)} home in_out"]}),
    (1.55, "dim", OPENING, {"amount": 0.6, "path": ["in 8", "hold 34", "out 9"]}),
    (RISE, "clip", OPENING, {"name": ATTACK, "amount": round(HANG_PACE, 3)}),
    (STAR, "sfx", OPENING, {"name": "fr_drop_fall"}),
    (SHOW, "show", OPENING, {"who": ACTOR}),
    (FALL, "clip", OPENING, {"name": ATTACK, "amount": round(FALL_PACE, 3)}),
    (HIT - 0.2, "sfx", OPENING, {"name": "fr_hit_hour"}),  # his own deep boom: loudest 0.29 s after its start
    (HIT - 0.17, "sfx", OPENING, {"name": "fr_drop_bass"}),  # a second, deeper one under it: loudest 0.2 s after its start
    (HIT, "clip", OPENING, {"name": ATTACK, "amount": 1.0}),
    (HIT, "fx_schedule", OPENING, {"name": MOVE}),
    (HIT, "light", OPENING, {"name": "violet", "amount": 1.1, "place": 0, "path": ["in 2", "hold 9", "out 34"]}),
    (HIT, "jolt", OPENING, {"amount": 1.5, "frames": 27}),
    # The whole world stands still for 1 / 30 / 0.15 = 0.22 s, on the picture where the camera has just jumped.
    (2 / FPS, "speed", FIRST_HIT, {"amount": 0.15, "frames": 1}),
    (CROUCH, "clip", FIRST_HIT, {"name": ATTACK, "amount": HOLD_PACE}),
    (CROUCH + HOLD, "clip", FIRST_HIT, {"name": ATTACK, "amount": round(RISE_PACE, 3)}),
    (0, "number", EACH_HIT, {}),
    (0, "sfx", EACH_HIT, {}),
    (0, "flash", EACH_HIT, {"amount": 0.25}),
    (0, "react", EACH_HIT, {"name": "heavy"}),
    (0, "gust", EACH_HIT, {"name": "away", "amount": 1.6, "frames": 16}),
    (0, "shake", EACH_HIT, {"tier": "heavy"}),
    # The others are pushed back in two steps and stay on their feet.
    (1 / FPS, "path", FIRST_HIT, {"who": TARGET, "path": ["4 away 0.45 out", "9 away 0.4", "14 away 0.7 out", "28 away 0.7", "42 home in_out"]}),
    # Only the marked hero is thrown off her feet.
    (2 / FPS, "react", FIRST_HIT, {"name": "launch", "marked_only": True}),
    (2 / FPS, "path", FIRST_HIT, {"who": TARGET, "marked_only": True, "path": ["5 up 1.1 away 1.0 rise", "13 away 2.1 fall", "18 away 2.4 out", "30 away 2.4", "44 home in_out"]}),
    (0.95, "react", FIRST_HIT, {"name": "get_up", "marked_only": True}),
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
    ("fr_drop_sky", STAR, CUT - STAR, 1, {"upright": True, "offset": STAR_AT}),
    ("fr_halo", STAR + 0.1, HIT - STAR - 0.15, 1, {"upright": True, "offset": STAR_AT}),
    ("fr_fall", FALL - 0.12, HIT - FALL + 0.2, 4, {"upright": True, "bone": "Hips"}),
    ("fr_drop_edge", SHOW, EDGE, 4, {"upright": False, "bone": "WeaponA_01_JNT"}),
]
HIT_FX = [
    ("fr_burst", 0, 0.55, 1, {"upright": True}),
    ("fr_drop_floor", 0, 1.75, 1, {"upright": True}),
    ("fr_pillar", 0, 1.2, 1, {"upright": True}),
    ("fr_arcs", 0.02, 1.25, 1, {"upright": True}),
    ("fr_drop_hit", 0.05, 0.9, 2, {"upright": True}),
    ("fr_ash", 0.6, 1.4, 1, {"upright": True}),
]

# (second, anchor, look_at, back, side, height, look_height, look_share, fov, roll, ease). Anchor 0 him, 1 the marked hero.
# Two rows on one frame are a cut. Ease: 0 even, 2 fast then settles, 5 soft at both ends, 7 slow then rushes.
LOW = (3.7, 3.7, 0.5)  # back, side, height of the landing camera: from the back right corner no slot of the row stands in the way
ABOVE = {"screen_place": (0, 0.22)}  # the looked-at point stands above the subtitle
CAMERA = [
    # From his side: the clip walks him 2 m back, and straight from the front he would go through the teal glow behind him.
    (0, 0, 1, -2.6, -8.8, 1.5, 2.7, 0, 47, 0, 0, ABOVE),
    (TURN, 0, 1, -2.0, -8.6, 1.5, 2.6, 0, 46, 0, 5, ABOVE),
    (GONE, 0, 1, -0.6, -7.8, 2.2, 0.9, 0, 44, 0, 5, ABOVE),
    (LOOK_DOWN, 0, 1, -0.4, -7.6, 2.3, 0.6, 0, 44, 0, 0, ABOVE),
    (LOOK_DOWN, 1, 0, 6.0, 2.8, 4.6, 0.7, 0.04, 40, 0, 0, ABOVE),
    (STAR, 1, 0, 4.7, 1.2, 3.5, 0.8, 0.03, 36, 2, 0, ABOVE),
    (STAR, 1, 0, 6.4, 2.6, 0.55, 12.6, 0.5, 50, 4, 0, ABOVE),
    (FALL, 1, 0, 5.4, 1.2, 0.55, 12.6, 0.5, 38, 0, 2, ABOVE),
    (CUT, 1, 0, 5.4, 1.2, 0.55, 9.6, 0.5, 42, 0, 7, ABOVE),
    (CUT, 1, 0, *LOW, 1.75, 0, 54, 2, 0),
    (HIT, 1, 0, *LOW, 1.75, 0, 54, 2, 0),
    # The blow: one step of the whole picture, held through the standstill, then a few slow swings, each smaller.
    (HIT, 1, 0, 3.5, 3.4, 0.35, 2.3, 0, 49, -7, 0),
    (HIT + 3 / FPS, 1, 0, 3.5, 3.4, 0.35, 2.3, 0, 49, -7, 0),
    (HIT + 6 / FPS, 1, 0, 3.8, 3.7, 0.6, 1.4, 0, 54, 4.5, 5),
    (HIT + 10 / FPS, 1, 0, 3.9, 3.8, 0.5, 2.05, 0, 53, -2.5, 5),
    (HIT + 14 / FPS, 1, 0, 4.0, 3.9, 0.6, 1.7, 0, 54, 1.0, 5),
    (HIT + 0.95, 1, 0, 4.8, 4.4, 0.9, 1.9, 0.02, 54, 0, 5),
    (HIT + 1.45, 1, 0, 8.0, 4.4, 2.6, 2.2, 0.2, 51, 0, 5),
]

# --- The effect looks: (name, shape, shader, material fields, layer fields) ---------------------------------------
QUAD, FLAT, CHUNKS, STREAKS, MESH = 0, 1, 4, 5, 10
ASIDE = math.sqrt(0.5)  # the landing camera looks at the hero from half behind, half beside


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
SKY_LONG = CUT - STAR
SKY = [
    ("depth", QUAD, "drop_sky", dict(prio=-6), dict(delay=0, life=SKY_LONG, size_start=46, size_end=52, grow_power=1, fade_in=0.12, fade_out=0)),
    ("bolts", QUAD, "drop_flare", dict(intensity=3.0, upright=0.34, prio=5), dict(delay=0, life=0.62, size_start=17, size_end=22, grow_power=3, fade_in=0, fade_out=0.6)),
    ("glint", QUAD, "sprite", dict(line(0.0, 1.6), prio=7), dict(delay=0.45, life=FALL - STAR - 0.55, size_start=9, size_end=11, grow_power=2, fade_in=0.15, fade_out=0.1)),
    ("sparks", STREAKS, "streaks", dict(motion=2, burst_speed=16.0, burst_drag=1.6, fall=0.6, stagger=0.1, size_min=0.03, size_max=0.1, color_a=HOT, color_b=MID, intensity=3.0,
                                        stretch=1.0, max_length=1.4), dict(delay=0, life=SKY_LONG, size_start=1, size_end=1, fade_in=0, fade_out=0.3, count=70, seed_value=9)),
]
HALO = [("halo", QUAD, "sprite", glow(MID, DEEP, 0.55, 1.6, prio=-2), dict(delay=0, life=HANGING, size_start=7, size_end=15, grow_power=3, fade_in=0.2, fade_out=0.3))]
BURST = [("spikes", QUAD, "drop_burst", dict(behind=1.9, prio=-2), dict(delay=0, life=0.55, size_start=16, size_end=17, grow_power=2, fade_in=0, fade_out=0.3, y=0.5))]
SOLID = dict(size_start=1, size_end=1, fade_in=0, fade_out=0)
BROKEN = [
    ("plates", FLAT, "drop_floor", dict(metres=15.0, prio=-4), dict(delay=0, life=1.75, size_start=15, size_end=15, fade_in=0, fade_out=0.2, y=0.03)),
    ("slabs", MESH, "drop_slab", {}, dict(SOLID, delay=0, life=1.75, mesh="drop_slabs")),
    ("stones", CHUNKS, "chunks", dict(motion=2, burst_speed=11.0, burst_drag=1.1, fall=17.0, floor_y=0.05, upward_bias=1.0, size_min=0.08, size_max=0.7, tumble=7.0,
                                      color_dark="Color(0.03, 0.025, 0.05, 1)", color_lit="Color(0.46, 0.38, 0.6, 1)", color_edge=MID, edge_intensity=1.1),
     dict(SOLID, delay=0, life=1.5, count=110, seed_value=12)),
    ("sparks", STREAKS, "streaks", dict(motion=2, burst_speed=17.0, burst_drag=2.0, fall=7.0, floor_y=0.05, upward_bias=0.9, size_min=0.02, size_max=0.07, color_a=HOT, color_b=MID,
                                        intensity=3.5, stretch=1.2, max_length=1.3, near_fade=1.5), dict(SOLID, delay=0, life=1.2, count=110, seed_value=3, fade_out=0.3, y=0.2)),
]
SPLASH = [
    ("flakes", CHUNKS, "chunks", dict(motion=2, burst_speed=5.0, burst_drag=1.6, fall=9.0, upward_bias=0.7, size_min=0.03, size_max=0.12, tumble=8.0, color_dark=BLACK, color_lit=DEEP,
                                      color_edge=MID, edge_intensity=0.8), dict(SOLID, delay=0, life=0.9, count=22, seed_value=6, y=1.0)),
    ("sparks", STREAKS, "streaks", dict(motion=2, burst_speed=9.0, burst_drag=2.6, fall=4.0, size_min=0.02, size_max=0.05, color_a=HOT, color_b=MID, intensity=3.0, stretch=1.2, max_length=0.7),
     dict(SOLID, delay=0, life=0.5, count=16, seed_value=8, fade_out=0.3, y=1.0)),
]


def shaft(name, squash, size, colours, delay, life, prio, x=0.0, lean=0.0, **more):
    """One upright flame of the pillar. It stands a little behind the landing place in the picture, so he and the hero stay in front."""
    dark, mid, hot = colours
    return (name, QUAD, "tex", dict(dict(main_tex="t:flame_wave", noise_tex="t:cloud_noise", face_camera=2, squash=squash, main_channel=6, color_dark=dark, color_mid=mid, color_hot=hot,
                                         taper=0.55, side_fade=0.9, noise_bite=0.95, noise_st="Vector4(1.6, 0.55, 0, 0)", noise_scroll="Vector2(0, -2)", dissolve_to=1.0, dissolve_start=0.4, prio=prio), **more),
            dict(delay=delay, life=life, size_start=size * 0.75, size_end=size, grow_power=8, fade_in=0.02, fade_out=0.35, x=-1.0 * ASIDE + x * ASIDE, z=-1.0 * ASIDE - x * ASIDE, y=size * 0.46,
                 rotation_degrees=(0, 0, lean)))


PILLAR = [
    shaft("shroud", 0.4, 13.0, (BLACK, "Color(0.13, 0.012, 0.3, 1)", "Color(0.18, 0.016, 0.38, 1)"), 0, 1.2, -1, lean=-4, opacity=0.85, additive=0.0),
    ("spire", MESH, "drop_arc", dict(sweep=0.05, melt_from=0.3, intensity=1.7, prio=0), dict(delay=0, life=1.15, size_start=1, size_end=1, fade_in=0, fade_out=0.3, mesh="drop_spire")),
]


def beam(name, squash, intensity, size, colour, prio):
    """Violet light along his blade: the bone lies at the grip and the blade runs along its z."""
    return (name, QUAD, "tex", dict(main_tex="t:cloud_noise", noise_tex="t:cloud_noise", face_camera=2, squash=squash, main_channel=6, color_dark=colour, color_mid=colour,
                                    color_hot=colour, additive=1.0, intensity=intensity, view_push=0.25, side_fade=0.5, inner_fade=0.4, outer_fade=0.4, prio=prio),
            dict(delay=0, life=EDGE, size_start=size, size_end=size, grow_power=1, fade_in=0.08, fade_out=0.3, rotation_degrees=(90, 0, 0), z=1.5))


BLADE = [beam("haze", 0.22, 0.6, 5.0, MID, 1), beam("flame", 0.07, 1.8, 4.9, HOT, 2)]


def picture(right, up, near):
    """A place given as the landing camera sees it: metres to the right, up, and toward the camera."""
    return (right * ASIDE + near * ASIDE, up, -right * ASIDE + near * ASIDE)


def spline(points, s):
    """A smooth line through points (Catmull-Rom), s from 0 to 1."""
    n = len(points) - 1
    i = min(int(s * n), n - 1)
    u = s * n - i
    a, b, c, d = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, n)]
    return tuple(0.5 * (2 * q + (r - p) * u + (2 * p - 5 * q + 4 * r - s_) * u * u + (3 * q - p - 3 * r + s_) * u ** 3) for p, q, r, s_ in zip(a, b, c, d))


def write_mesh(name, rows):
    with open(f"assets/effects/flame_reaver/{name}.obj", "w") as out:
        out.write("# written by pipeline/flame_reaver/skill05/build.py\n" + "\n".join(rows) + "\n")


def ribbon(name, middle, widths, steps=150, across=8):
    """A band along a line in the picture of the landing camera. U runs along it, V from the outer edge (0) to the inner one (1).
    Fine rows across: with only two edges the lines inside the band come out as saw teeth."""
    rows = []
    for i in range(steps + 1):
        s = i / steps
        here, there = spline(middle, max(s - 0.004, 0)), spline(middle, min(s + 0.004, 1))
        way = (there[0] - here[0], there[1] - here[1])
        far = math.hypot(*way) or 1
        out_ = (way[1] / far, -way[0] / far)  # to the right of the way, turned outward by the sign of the width
        at, wide = spline(middle, s), spline(widths, s)[0]
        for c in range(across + 1):
            v = c / across
            rows.append("v %.4f %.4f %.4f" % picture(at[0] + out_[0] * wide * (0.5 - v), max(at[1] + out_[1] * wide * (0.5 - v), 0.06), at[2] + 0.12 * v))
            rows.append(f"vt {s:.4f} {1 - v:.4f}")
    n = across + 1
    for i in range(steps):
        for c in range(across):
            a = i * n + c + 1
            rows.append(f"f {a}/{a} {a + 1}/{a + 1} {a + n + 1}/{a + n + 1}")
            rows.append(f"f {a}/{a} {a + n + 1}/{a + n + 1} {a + n}/{a + n}")
    write_mesh(name, rows)


# (right, up, near) along the middle of each crescent, and its width: Star Rail's left one curls back into a loop, its right one leaves the picture
LEFT_ARC = [(0.5, 0.25, 0.3), (-1.2, 0.3, 0.5), (-2.9, 0.8, 0.6), (-3.8, 1.9, 0.4), (-3.4, 3.0, 0.0), (-2.2, 3.4, -0.5), (-1.1, 2.9, -0.9)]
RIGHT_ARC = [(-0.5, 0.25, 0.3), (1.2, 0.3, 0.6), (2.9, 0.85, 0.9), (4.4, 1.9, 1.0), (5.6, 3.3, 0.9), (6.4, 5.0, 0.6)]
LEFT_WIDE = [(-0.1,), (-0.45,), (-0.95,), (-1.3,), (-1.15,), (-0.7,), (-0.02,)]
RIGHT_WIDE = [(0.1,), (0.5,), (1.05,), (1.3,), (1.0,), (0.05,)]
# the pillar: a bent blade of light that leaves the picture at the top, its white edge on the left, violet to the right
SPIRE = [(-0.75, 0.05, -1.1), (-0.95, 1.6, -1.1), (-0.85, 3.4, -1.1), (-0.35, 5.4, -1.1), (0.5, 7.6, -1.1), (1.7, 10.0, -1.1)]
SPIRE_WIDE = [(-1.9,), (-1.25,), (-1.15,), (-1.2,), (-1.1,), (-0.5,)]


def slabs(name):
    """Broken slabs around the landing place, their outer ends up, low where the camera looks in and where the hero flies."""
    rng = random.Random(5)
    rows, count = [], 0
    for ring, (far, many, long) in enumerate([(1.7, 7, 1.35), (2.8, 9, 1.6), (4.0, 10, 1.2)]):
        for i in range(many):
            turn = (i + rng.uniform(-0.3, 0.3)) / many * math.tau + ring * 0.4
            r = far + rng.uniform(-0.25, 0.25)
            look = math.degrees(abs((turn - math.pi / 4 + math.pi) % math.tau - math.pi))  # from the direction of the camera
            back = math.degrees(abs((turn - math.pi / 2 + math.pi) % math.tau - math.pi))  # from the way the hero flies
            low = 0.3 if look < 45 or back < 30 else 1.0
            tilt = math.radians(rng.uniform(28, 62)) * (0.35 + 0.65 * low)
            length, wide, thick = long * rng.uniform(0.75, 1.25) * (0.5 + 0.5 * low), rng.uniform(0.8, 1.6), rng.uniform(0.2, 0.4)
            corners = [(0, -wide * rng.uniform(0.3, 0.5)), (length * rng.uniform(0.7, 1), -wide * rng.uniform(0.25, 0.5)), (length * 1.1, wide * rng.uniform(-0.15, 0.2)),
                       (length * rng.uniform(0.6, 0.95), wide * rng.uniform(0.3, 0.5)), (-0.1, wide * rng.uniform(0.3, 0.5))]
            twist = rng.uniform(-0.35, 0.35)
            if look < 40 and ring > 0:
                continue  # right in front of the camera it would only be a big dark box

            def place(along, across, high):
                along, across = along * math.cos(twist) - across * math.sin(twist), along * math.sin(twist) + across * math.cos(twist)
                out_, up = r + along * math.cos(tilt) - high * math.sin(tilt), along * math.sin(tilt) + high * math.cos(tilt) - 0.12
                return (out_ * math.cos(turn) - across * math.sin(turn), up, out_ * math.sin(turn) + across * math.cos(turn))

            top, under = [place(a, c, 0) for a, c in corners], [place(a, c, -thick) for a, c in corners]
            faces = [top, under[::-1]] + [[under[k], under[(k + 1) % 5], top[(k + 1) % 5], top[k]] for k in range(5)]
            middle = [sum(q[k] for q in top + under) / 10 for k in range(3)]
            chance = rng.random()
            for face in faces:
                a, b, c = face[:3]
                u, v = [b[k] - a[k] for k in range(3)], [c[k] - a[k] for k in range(3)]
                n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]
                size = math.sqrt(sum(x * x for x in n)) or 1
                sign = 1 if sum(n[k] * (a[k] - middle[k]) for k in range(3)) > 0 else -1
                rows.append("vn %.4f %.4f %.4f" % tuple(sign * x / size for x in n))
                for q in face:
                    rows += ["v %.4f %.4f %.4f" % q, "vt %.4f %.4f" % (chance, 1 - min(max(q[1], 0), 1))]
                first, normal = count + 1, sum(row.startswith("vn") for row in rows)
                count += len(face)
                for k in range(1, len(face) - 1):
                    rows.append("f " + " ".join(f"{x}/{x}/{normal}" for x in (first, first + k, first + k + 1)))
    write_mesh(name, rows)


def crescent(side, delay):
    mesh = f"drop_arc_{side}"
    band = lambda name, more, near, prio, y: (name, MESH, "drop_arc", dict(more, prio=prio),
                                              dict(delay=delay, life=1.2, size_start=0.97, size_end=1.1, grow_power=3, fade_in=0, fade_out=0.25, x=near * ASIDE, z=near * ASIDE, y=y, mesh=mesh))
    return [band("shade", dict(shade=True), -0.25, 2, -0.1), band("light", {}, 0.0, 3, 0.05)]


ARCS = crescent("left", 0) + crescent("right", 0.03)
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
        out.append(f'[sub_resource type="Resource" id="key_{i}"]\nscript = ExtResource("2")\nframe = {f(row[0])}\npath = 0\nsize_from = 0\n' + "".join(f"{k} = {v}\n" for k, v in zip(names, row[1:]))
                   + "".join(f"{k} = Vector2{v}\n" for more in row[11:] for k, v in more.items()))
    out.append(f'[resource]\nscript = ExtResource("1")\nfps = {FPS}\nholds_camera = true\nhides_tags = true\nnumbers_follow = true\nkeys = Array[ExtResource("2")]([%s])\n' % ", ".join(f'SubResource("key_{i}")' for i in range(len(CAMERA))))
    save(path, out)


SHADERS = {"tex": "gravity_fx_textured", "sprite": "gravity_fx_sprite", "shade": "gravity_fx_shade", "disk": "gravity_fx_disk", "streaks": "gravity_fx_streaks", "chunks": "gravity_fx_chunks"}


def shader_file(key):
    return f"game/battle/{SHADERS[key]}.gdshader" if key in SHADERS else f"assets/effects/flame_reaver/{key}.gdshader"


def look(name, layers):
    used = {(s, "Shader", shader_file(s)) for _, _, s, _, _ in layers}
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
        lay["offset"] = (lay.pop("x", 0), lay.pop("y", 0), lay.pop("z", 0))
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
ribbon("drop_arc_left", LEFT_ARC, LEFT_WIDE)
ribbon("drop_arc_right", RIGHT_ARC, RIGHT_WIDE)
ribbon("drop_spire", SPIRE, SPIRE_WIDE)
slabs("drop_slabs")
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
look("fr_drop_sky", SKY)
look("fr_drop_floor", BROKEN)
look("fr_pillar", PILLAR)
look("fr_drop_hit", SPLASH)
look("fr_drop_edge", BLADE)
hit_mark("content/clip_marks/flame_reaver.tres")
