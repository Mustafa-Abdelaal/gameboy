"""Writes the timing of Archer's ultimate into its game files: camera track, effect schedules, timeline, the two pieces of his recorded sound.
Run from the repo's top folder: python3 pipeline/archer/ultimate/build.py, then python3 tools/fx/make_archer_ult.py (the beams are placed
with the camera), then import. The moments are in times.py, the reasons in shot-table.md."""
import array
import json
import math
import re
import wave
from pathlib import Path

from times import *

HERE = Path(__file__).resolve().parent
P = Path("content/presentation")
FX = "res://assets/effects/archer/archer_ult_%s.tscn"
f = lambda s: round(s * FPS)
frame = lambda s: round((s - FULL) * FPS)  # of the recorded camera


# --- camera: Star Rail's recording, with our own shots written into it ----------------------------------------------
def ease(u):
    u = min(max(u, 0.0), 1.0)
    return u * u * (3 - 2 * u)


def along(keys, t):
    """Values between keys, slowing at each one: every wave gives the camera its own push."""
    for (a, *va), (b, *vb) in zip(keys, keys[1:]):
        if t <= b:
            u = ease((t - a) / (b - a))
            return [x + (y - x) * u for x, y in zip(va, vb)]
    return list(keys[-1][1:])


def turned(yaw, pitch):  # radians; +yaw towards +X, which is his left
    return [math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)]


def seen_at(eye, yaw, pitch, roll, fov, point):
    d = turned(yaw, pitch)
    right = [-math.cos(yaw), 0.0, math.sin(yaw)]
    up = [right[1] * d[2] - right[2] * d[1], right[2] * d[0] - right[0] * d[2], right[0] * d[1] - right[1] * d[0]]
    v = [p - e for p, e in zip(point, eye)]
    dot = lambda a, b: sum(x * y for x, y in zip(a, b))
    c, s = math.cos(math.radians(roll)), math.sin(math.radians(roll))
    x, y, z = dot(v, right) * c + dot(v, up) * s, dot(v, up) * c - dot(v, right) * s, dot(v, d)
    k = math.tan(math.radians(fov) / 2)
    return 0.5 + x / z / k / 2 * 9 / 16, 0.5 - y / z / k / 2


def aim(eye, point, place, roll, fov):
    """The look direction that puts `point` on `place` of the picture."""
    yaw, pitch = 0.0, 0.0
    for _ in range(30):
        x, y = seen_at(eye, yaw, pitch, roll, fov, point)
        wide = math.radians(fov)
        yaw += (place[0] - x) * wide * 16 / 9 * 0.8
        pitch += (place[1] - y) * wide * 0.8
    return turned(yaw, pitch)


BEHIND_HIM = [  # second, x, y, z, yaw, pitch (degrees): beside his heel, creeping in and up
    (BEHIND, -0.70, 0.14, -2.75, -9, 17.0), (SKY_CUT, -0.52, 0.30, -2.15, -7, 19.5)]
ENEMY_SHOT = [  # second, x, y, z from the enemy, his place in the picture, roll, fov
    (7.00, -0.32, 0.29, -12.84, 0.615, 0.690, 3.96, 46.1), (HIT1 + 0.06, -0.33, 0.26, -12.0, 0.560, 0.735, 3.8, 46.1), (WAVE2 - 0.08, -0.34, 0.24, -11.7, 0.550, 0.745, 3.7, 46.1),
    (WAVE2 + 0.06, -0.35, 0.24, -10.7, 0.545, 0.755, 3.6, 46.1), (WAVE3 - 0.10, -0.35, 0.24, -10.4, 0.545, 0.755, 3.6, 46.1), (WAVE3 + 0.08, -0.36, 0.25, -7.9, 0.540, 0.730, 3.6, 46.1),
    (HUSH, -0.36, 0.25, -7.7, 0.540, 0.735, 3.6, 46.1), (HUSH + 0.15, -0.37, 0.22, -13.2, 0.530, 0.800, 3.8, 47.0), (HIT2, -0.37, 0.20, -13.6, 0.530, 0.805, 3.9, 47.0)]
OPENS = FULL + 0.25           # his eyes start shut and open here
QUAKE = [(HIT2, 0.050, 0.30), (FIRE + 0.10, 0.035, 0.45)]   # the far picture jumps up and down: second, share of the look, how fast it dies
# every wave knocks the picture: up by this share and tilted by these degrees at once, it stands there while the wave holds (HOLDS in
# times.py), swings half as far back the other way and is still again
KICKS = [(HIT1, 0.022, 0.6), (WAVE2, 0.038, -1.1), (WAVE3, 0.065, 1.8)]
SMALL = 0.35                 # seen from the sky he is moved this share of the way up to the lens, so he is as big as in Star Rail's film
FAR = frame(HIT2) + 1        # under the first drawing the camera stands far back, where Star Rail films the fire from
HSR_FAR, LAST = 398, frame(HOME) + 6
FAR_UP = 0.5                 # metres above Star Rail's: our ground is flat, and at grazing height it can't be seen


SHAKE = 0.0045   # how much the look shivers when the hanging swords are about to fall
CLOSER = 6.0     # degrees the picture closes in while they shake


def tension(t, look, fov):
    """The held breath before the fall: the picture closes in slowly and starts to shiver with the swords."""
    if not TREMBLE <= t < ARM:
        return look, fov
    u = min((t - TREMBLE) / (DROP - TREMBLE), 1.0)
    d = [math.sin(t * w) * SHAKE * u * u for w in (97.0, 131.0, 113.0)]
    return [a + b for a, b in zip(look, d)], fov - CLOSER * u * u


def mul3(v, k):
    return [x * k for x in v]


def knocked(t):
    """How far the waves have knocked the picture: share of its height, degrees of tilt."""
    up, tilt = 0.0, 0.0
    for (at, share, roll), (_, pictures) in zip(KICKS, HOLDS):
        since = t - at - (pictures + 1) / FPS
        now = 0.0 if t < at else 1.0 if since <= 0 else math.exp(-since / 0.045) * math.cos(since * 42)
        up, tilt = up + share * now, tilt + roll * now
    return up, tilt


def camera():
    raw = json.loads((HERE / "hsr_camera.json").read_text())
    three = lambda n: [raw[n][i:i + 3] for i in range(0, len(raw[n]), 3)]
    pos, look, body, roll, fov = three("positions"), three("looks"), three("body_offsets"), raw["rolls"], raw["fovs"]
    out = []
    for i in range(LAST + 1):
        t = FULL + i / FPS
        j = min(i, len(fov) - 1)
        if frame(BEHIND) <= i < 122:
            x, y, z, yaw, pitch = along([BEHIND_HIM[0], BEHIND_HIM[1]], t)
            out.append(([x, y, z], turned(math.radians(yaw), math.radians(pitch)), 0.0, 51.282, [0, 0, 0]))
        elif i >= FAR:
            j = min(HSR_FAR + i - FAR, len(fov) - 1)
            x, y, z = pos[j]
            a, b, c = look[j]
            b += sum(k * math.exp(-(t - at) / fade) * math.cos((t - at) * 62) for at, k, fade in QUAKE if t >= at)
            out.append(([x, y + FAR_UP, z], [a, b, c], roll[j], fov[j], body[HSR_FAR]))
        elif t >= 7.0:
            x, y, z, sx, sy, r, v = along(ENEMY_SHOT, held(t))
            up, tilt = knocked(t)
            sy, r = sy + up, r + tilt
            out.append(([x, y, z], aim([x, y, z], [0, 1.0, 0], (sx, sy), r, v), r, v, body[340]))
        else:
            seen, wide = tension(t, look[j], fov[j])
            there = mul3(pos[j], SMALL) if SKY_CUT <= t < ARM else body[j]
            out.append((pos[j], seen, roll[j], wide, there))
    path = P / "camera/tracks/archer_ultimate.tres"
    text = path.read_text()
    flat = lambda k: ", ".join("%.5g" % v for o in out for v in o[k])
    for name, value in {"positions": f"PackedVector3Array({flat(0)})", "looks": f"PackedVector3Array({flat(1)})", "body_offsets": f"PackedVector3Array({flat(4)})",
                        "rolls": "PackedFloat32Array(%s)" % ", ".join("%.5g" % o[2] for o in out), "fovs": "PackedFloat32Array(%s)" % ", ".join("%.5g" % o[3] for o in out),
                        "cuts": f"PackedInt32Array({frame(FACE_ENDS)}, {frame(BEHIND)}, 122, 288, {FAR})", "end_frame": str(LAST)}.items():
        text, n = re.subn(rf"\n{name} = .*", lambda m: f"\n{name} = {value}", text)
        assert n == 1, name
    path.write_text(text)


# --- effect schedules: file -> [(scene, start, seconds, attach)]. "" starts with the move, _rain with hit 1, _blast with hit 2 ---
SCHEDULES = {
    "": [("splash", 0.0, 0.8, 3), ("flames", 0.6, 1.53, 0), ("lights", FULL, SKY_CUT - FULL, 0), ("sky_swords", 3.27, 2.75, 5), ("below", SKY_CUT, ARM - SKY_CUT, 5), ("streaks", 3.27, 2.75, 3), ("sweep", 6.03, 0.8, 5),
         ("rain_first", ENEMY - 0.06, HIT2 - ENEMY + 0.3, 6)],
    "_rain": [("rain", 0.0, HIT2 - HIT1 + 0.3, 6), ("blade", HUSH - HIT1 - 0.05, HOME - HUSH + 0.07, 6)],
    "_blast": [("flare", 0.0, 0.5, 5), ("blast", FIRE - HIT2, HOME - FIRE + 0.02, 6), ("blink", HOME - HIT2 - 0.14, 0.34, 5), ("after", HOME - HIT2, 1.1, 6)],
}


def schedules():
    for name, entries in SCHEDULES.items():
        out = '[gd_resource type="Resource" script_class="FxSchedule" format=3]\n\n[ext_resource type="Script" path="res://game/content_types/fx_schedule.gd" id="schedule"]\n[ext_resource type="Script" path="res://game/content_types/fx_schedule_entry.gd" id="entry"]\n'
        out += "".join(f'[ext_resource type="PackedScene" path="{FX % s}" id="{s}_scene"]\n' for s, *_ in entries)
        for s, at, secs, attach in entries:
            out += f'\n[sub_resource type="Resource" id="{s}"]\nscript = ExtResource("entry")\nscene = ExtResource("{s}_scene")\nstart = {at:.3f}\nseconds = {secs:.3f}\nattach = {attach}\n'
        out += '\n[resource]\nscript = ExtResource("schedule")\nentries = Array[ExtResource("entry")]([%s])\n' % ", ".join(f'SubResource("{s}")' for s, *_ in entries)
        (P / f"fx_schedules/archer_ultimate{name}.tres").write_text(out)


# --- timeline: (second, kind, scope, extra lines). Scope 0 = the opening, 1 = each hit, 3 = from hit 1, 2 = from hit 2 --------
def way(at, points):
    return "path = PackedStringArray(" + ", ".join(f'"{f(s) - f(at)} {w}"' for s, w in points) + ")"


def light(at, scope, name, amount, place, path):
    return (at, "light", scope, f'name = &"{name}"\namount = {amount}\nplace = {place}\npath = PackedStringArray({", ".join(chr(34) + p + chr(34) for p in path)})')


named = lambda n: f'name = &"{n}"'
jolt = lambda at, scope, amount, frames: (at, "jolt", scope, f"amount = {amount}\nframes = {frames}")
CUES = [
    (0.0, "charge", 0, ""), (0.0, "takeover", 0, ""), (0.0, "camera_move", 0, named("archer_ult_face")), (0.0, "clip", 0, named("imported/Ani_Skill03_Ready")),
    (0.0, "fx_schedule", 0, named("archer_ultimate")), (0.0, "sfx", 0, named("archer_ult_mark")),
    (FULL, "clip", 0, named("imported/Ani_Skill03_Full")), (FULL, "sfx", 0, named("archer_ult_cast")),
    (FULL, "face", 0, named("blink") + "\ncut = true"), (OPENS, "face", 0, named("determined")),
    (FACE_ENDS, "set", 0, 'name = &"unlimited_blade_works"\npath = PackedStringArray("%d open", "%d idle", "%d sky", "%d>%d field")' % tuple(f(s) - f(HIT1) for s in (FACE_ENDS, 2.833, SKY_CUT + 0.017, ARM + 0.017, HOME + 0.1))),
    (FACE_ENDS, "hide", 0, ""), (BEHIND, "gust", 0, 'name = &"away"\namount = 1.0\nframes = 36\nwho = 1'),
    (ARM, "show", 0, ""), (ARM, "dim", 0, 'amount = 0.7\npath = PackedStringArray("in 2", "hold 37", "out 3")'),  # the burning sky is behind him
    # round one: the single blades
    (HIT1, "fx_schedule", 3, named("archer_ultimate_rain")), (HIT1, "number", 1, ""), (HIT1, "sfx", 1, ""), (HIT1, "flash", 1, "amount = 0.6"), (HIT1, "react", 3, named("heavy")),
    jolt(HIT1, 3, 0.5, 4), light(HIT1, 3, "azure", 1.0, 0, ["in 2", "hold 2", "out 8"]), (HIT1, "hitstop", 3, "frames = 3\namount = 1.0"),
    # the dense wave, then everything at once: he is knocked again each time, further each time
    (WAVE2, "react", 3, named("heavy")), (WAVE2, "flash", 3, "amount = 0.6"), (WAVE2, "sfx", 3, named("archer_ult_wave")), jolt(WAVE2, 3, 0.8, 6), light(WAVE2 - 1 / FPS, 3, "azure", 1.4, 0, ["in 2", "hold 4", "out 8"]), (WAVE2, "hitstop", 3, "frames = 5\namount = 1.0"),
    (WAVE3, "react", 3, named("heavy")), (WAVE3, "flash", 3, "amount = 0.9"), (WAVE3, "sfx", 3, named("archer_ult_converge")), jolt(WAVE3, 3, 1.3, 8), light(WAVE3 - 1 / FPS, 3, "azure", 2.0, 0, ["in 2", "hold 6", "out 10"]), (WAVE3, "hitstop", 3, "frames = 7\namount = 1.0"),
    (HIT1, "path", 3, way(HIT1, [(HIT1 + 0.02, "away 0.25 out"), (HIT1 + 0.06, "away 0.25"), (WAVE2 - 0.04, "away 0.12"), (WAVE2 + 0.02, "away 0.6 out"), (WAVE2 + 0.09, "away 0.6"), (WAVE3 - 0.05, "away 0.45"), (WAVE3 + 0.02, "up 0.55 away 0.85 out"), (WAVE3 + 0.115, "up 0.55 away 0.85"), (HUSH + 0.04, "up 1.35 away 0.9 out"), (HUSH + 0.2, "away 0.9 fall"), (HIT2, "away 0.9"), (HIT2 + 0.1, "home")])),
    (HUSH, "music", 3, 'name = &"out"\nframes = 50'),
    # the huge blade
    (HIT2, "fx_schedule", 2, named("archer_ultimate_blast")), (HIT2, "hitstop", 2, "frames = 4"), (HIT2, "sfx", 2, named("archer_ult_pierce")), jolt(HIT2, 2, 1.5, 60),
    (HIT2, "react", 2, named("launch")), (HIT2, "path", 2, way(HIT2, [(HIT2 + 0.03, "away 0.8"), (FIRE, "up 1.0 away 0.6 out"), (FIRE + 0.3, "up 3.0 toward 0.6 spin 0.7 out"), (FIRE + 0.75, "toward 1.6 spin 1 fall"), (HOME + 0.45, "toward 1.7 spin 1"), (HOME + 1.0, "home in_out")])),
    light(FIRE, 2, "fire", 2.0, 0, ["in 2", "hold 20", "out 38"]), (HIT2 + 0.08, "hide", 2, "who = 1"),
    (HOME, "camera_shot", 2, named("cut_home")), (HOME, "show", 2, "who = 1"), (HOME + 0.034, "return", 2, ""), (HOME + 0.3, "react", 2, named("get_up")),
]
BEATS = [("windup", 0, FULL), ("face", FULL, FACE_ENDS), ("world", FACE_ENDS, SKY_CUT), ("swords", SKY_CUT, ARM), ("sweep", ARM, HIT1 - 0.3), ("rain", HIT1 - 0.3, HUSH), ("hush", HUSH, HIT2), ("fireball", HIT2, HOME), ("return", HOME, HOME + 0.25)]


def timeline():
    out = '[gd_resource type="Resource" script_class="MoveTimeline" format=3]\n\n[ext_resource type="Script" path="res://game/content_types/move_timeline.gd" id="1"]\n[ext_resource type="Script" path="res://game/content_types/timeline_beat.gd" id="2"]\n[ext_resource type="Script" path="res://game/content_types/timeline_cue.gd" id="3"]\n\n'
    for i, (n, a, b) in enumerate(BEATS):
        out += f'[sub_resource type="Resource" id="beat_{i}"]\nscript = ExtResource("2")\nname = &"{n}"\nstart_frame = {f(a)}\nend_frame = {f(b)}\ncolor = Color({0.2 + 0.08 * i:.2f}, 0.45, 0.8, 1)\n\n'
    for i, (s, kind, scope, extra) in enumerate(CUES):
        out += f'[sub_resource type="Resource" id="cue_{i}"]\nscript = ExtResource("3")\nframe = {f(s) - f(HIT2 if scope == 2 else HIT1)}\nkind = &"{kind}"\nscope = {scope}\n' + (extra + "\n" if extra else "") + "\n"
    refs = lambda n, c: ", ".join(f'SubResource("{n}_{i}")' for i in range(c))
    out += f'[resource]\nscript = ExtResource("1")\nid = &"archer_ultimate"\nfps = {FPS}\ncontact_frame = {f(HIT1)}\nfallback_hit_gap_frames = {f(HIT2) - f(HIT1)}\nhits_in_turn = true\nhits_in_rounds = true\nno_impact_drawing = true\n'
    out += f'beats = Array[ExtResource("2")]([{refs("beat", len(BEATS))}])\ncues = Array[ExtResource("3")]([{refs("cue", len(CUES))}])\n'
    (P / "timelines/archer_ultimate.tres").write_text(out)


# --- sound: his recorded ultimate, cut in two at its own quiet moment so that our silence fits between ---------------------
SFX = Path("assets/audio/archer/sfx")
QUIET, BLOW = 6.57, 6.64  # seconds into the recording


def sound():
    with wave.open(str(SFX / "Ev_sfx_avatar_Archer_Skill03_02.wav")) as w:
        shape, data = w.getparams(), array.array("h", w.readframes(w.getnframes()))
    wide, rate = shape.nchannels, shape.framerate
    for name, a, b, out in (("rise", 0.0, QUIET, 0.08), ("blow", BLOW, len(data) / wide / rate, 0.3)):
        piece = data[int(a * rate) * wide:int(b * rate) * wide]
        n = int(out * rate) * wide
        for i in range(n):
            piece[len(piece) - 1 - i] = int(piece[len(piece) - 1 - i] * (i // wide * wide) / n)
        with wave.open(str(SFX / f"Ev_sfx_avatar_Archer_Skill03_02_{name}.wav"), "wb") as w:
            w.setparams(shape)
            w.writeframes(piece.tobytes())


if __name__ == "__main__":
    camera()
    schedules()
    timeline()
    sound()
