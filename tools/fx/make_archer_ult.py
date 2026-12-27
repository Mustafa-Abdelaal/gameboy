#!/usr/bin/env python3
"""Writes the effect scenes of Archer's ultimate (assets/effects/archer/archer_ult_*.tscn).

Every sword is one of the six models taken from Star Rail (assets/props/blade_works/sword_field1-6.res) and stands where
Star Rail's own film shows it: the pixel places below were read off frames of 465 x 261.5 pixels, at the film second given.
Our second = film second - 1.40. Run: python3 tools/fx/make_archer_ult.py, then import."""
import math
import random
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/effects/archer"
RES = "res://assets/effects/archer/"
W, H = 465.0, 261.5
SWORD_LONG = 1.68   # hilt end to tip of the models
GRIP = 0.18


def add(a, b): return [x + y for x, y in zip(a, b)]
def sub(a, b): return [x - y for x, y in zip(a, b)]
def mul(a, k): return [x * k for x in a]
def dot(a, b): return sum(x * y for x, y in zip(a, b))
def cross(a, b): return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
def norm(a): return mul(a, 1.0 / max(math.sqrt(dot(a, a)), 1e-9))


def num(x):
    s = "%.5g" % x
    return "0.0" if s in ("0", "-0") else s


def basis_text(x, y, z, o):
    rows = [v for i in range(3) for v in (x[i], y[i], z[i])]
    return "Transform3D(%s)" % ", ".join(num(v) for v in rows + list(o))


def rows(x, y, z, o):
    return [v for i in range(3) for v in (x[i], y[i], z[i], o[i])]


def ray(px, fov):
    k = math.tan(math.radians(fov) / 2)
    return [(px[0] / W * 2 - 1) * k * 16 / 9, (1 - px[1] / H * 2) * k, -1.0]


def sword(tip, hilt, eye=(0, 0, 0)):
    long = sub(tip, hilt)
    size = math.sqrt(dot(long, long)) / SWORD_LONG
    y = norm(long)
    view = norm(sub(mul(add(tip, hilt), 0.5), list(eye)))
    z = norm(cross(y, view))
    x = cross(y, z)
    return mul(x, size), mul(y, size), mul(z, size), add(hilt, mul(y, GRIP * size))


class Scene:
    def __init__(self, name, length, comment_root):
        self.name, self.length, self.root = name, length, comment_root
        self.ext, self.subs, self.nodes, self.tracks = {}, [], [], []

    def res(self, kind, path):
        if path not in self.ext:
            self.ext[path] = (kind, "e%d" % len(self.ext))
        return 'ExtResource("%s")' % self.ext[path][1]

    def sub(self, kind, ident, lines):
        self.subs.append('[sub_resource type="%s" id="%s"]\n%s\n' % (kind, ident, "\n".join(lines)))
        return 'SubResource("%s")' % ident

    def material(self, ident, shader, priority=0, **values):
        lines = ["render_priority = %d" % priority, "shader = " + self.res("Shader", RES + shader)]
        lines += ["shader_parameter/%s = %s" % kv for kv in values.items()]
        return self.sub("ShaderMaterial", ident, lines)

    def node(self, name, lines, kind="MeshInstance3D", parent="."):
        self.nodes.append('[node name="%s" type="%s" parent="%s"]\n%s\n' % (name, kind, parent, "\n".join(lines)))

    def track(self, path, times, values, update=0):
        keep = [(t, v) for t, v in zip(times, values)]
        self.tracks.append((path, [t for t, _ in keep], [v for _, v in keep], update))

    def clock(self, name):
        self.track(name + ":material_override:shader_parameter/t", [0, self.length], ["0.0", num(self.length)])

    def many(self, name, mesh, material, items, clock=True):
        data = ", ".join(num(v) for item in items for v in item)
        m = self.sub("MultiMesh", "mm_" + name, ["transform_format = 1", "use_custom_data = true", "mesh = " + mesh,
                     "instance_count = %d" % len(items), "buffer = PackedFloat32Array(%s)" % data])
        self.node(name, ["material_override = " + material, "cast_shadow = 0", "extra_cull_margin = 400.0", "multimesh = " + m],
                  "MultiMeshInstance3D")
        if clock:
            self.clock(name)

    def write(self):
        lines = ["length = %s" % num(self.length)]
        for i, (path, times, values, update) in enumerate(self.tracks):
            lines += ['tracks/%d/type = "value"' % i, "tracks/%d/imported = false" % i, "tracks/%d/enabled = true" % i,
                      'tracks/%d/path = NodePath("%s")' % (i, path), "tracks/%d/interp = 1" % i, "tracks/%d/loop_wrap = false" % i,
                      "tracks/%d/keys = {" % i, '"times": PackedFloat32Array(%s),' % ", ".join(num(t) for t in times),
                      '"transitions": PackedFloat32Array(%s),' % ", ".join("1" for _ in times),
                      '"update": %d,' % update, '"values": [%s]' % ", ".join(values), "}"]
        clip = self.sub("Animation", "play", lines)
        lib = self.sub("AnimationLibrary", "clips", ["_data = {", '&"play": ' + clip, "}"])
        self.node("AnimationPlayer", ["libraries = {", '&"": ' + lib, "}", 'autoplay = "play"'], "AnimationPlayer")
        out = ["[gd_scene format=3]\n"]
        out += ['[ext_resource type="%s" path="%s" id="%s"]' % (k, p, i) for p, (k, i) in self.ext.items()]
        out += [""] + self.subs + ['[node name="%s" type="Node3D"]\n' % self.root] + self.nodes
        (OUT / (self.name + ".tscn")).write_text("\n".join(out))


def col(r, g, b): return "Color(%g, %g, %g, 1)" % (r, g, b)
def tex(s, name): return s.res("Texture2D", RES + "textures/%s.png" % name)
def quad(s): return s.sub("QuadMesh", "quad", [])
def field(s, kind): return s.res("ArrayMesh", "res://assets/props/blade_works/sword_field%d.res" % kind)


def steel(s, shell=True, **more):
    nxt = {}
    if shell:
        s.material("glass", "archer_ult_shell.gdshader", 1)
        nxt["next"] = 1
    lines = dict(paint=s.res("Texture2D", "res://assets/weapons/archer_field_swords/archer_field_swords_color.png"), **more)
    m = s.material("steel", "archer_ult_sword.gdshader", 0, **lines)
    if shell:
        s.subs[-1] = s.subs[-1].replace("render_priority = 0", 'render_priority = 0\nnext_pass = SubResource("glass")')
    return m


# ---------------------------------------------------------------- the swords printed in the sky
SKY = {  # name: (model, depth of the tip in metres, {film second: (tip, hilt)})
    "S1": (1, 9.0, {4.6: ((90, 193), (350, -10)), 4.8: ((148, 195), (350, -5)), 5.0: ((180, 188), (290, 80)),
                    5.2: ((187, 177), (265, 88)), 5.4: ((180, 155), (232, 95)), 5.6: ((160, 125), (190, 75)),
                    5.8: ((130, 88), (140, 40)), 6.0: ((155, 45), (160, 0)), 6.2: ((165, 5), (168, -40))}),
    "S2": (3, 12.0, {4.6: ((118, 88), (158, 55)), 4.8: ((67, 140), (145, 62)), 5.0: ((75, 143), (135, 65)),
                     5.2: ((78, 137), (115, 75)), 5.4: ((78, 125), (92, 60)), 5.6: ((50, 100), (52, 32)),
                     5.8: ((15, 60), (8, 0)), 6.0: ((-15, 20), (-25, -40))}),
    "S3": (5, 8.0, {4.8: ((300, 330), (640, 20)), 5.0: ((180, 230), (430, 10)), 5.2: ((230, 195), (375, 65)),
                    5.4: ((232, 172), (305, 92)), 5.6: ((210, 137), (258, 80)), 5.8: ((180, 88), (200, 45)),
                    6.0: ((258, 45), (285, 5)), 6.2: ((290, 0), (312, -45))}),
    "S4": (2, 8.0, {5.2: ((430, 330), (700, 60)), 5.4: ((310, 210), (470, 30)), 5.6: ((303, 150), (400, 45)),
                    5.8: ((275, 92), (320, 35)), 6.0: ((320, 50), (350, 25)), 6.2: ((345, 30), (375, -5)), 6.4: ((370, 0), (400, -35))}),
    "S5": (4, 6.0, {5.4: ((520, 330), (760, 220)), 5.6: ((368, 225), (560, 105)), 5.8: ((218, 230), (520, 115)),
                    6.0: ((400, 160), (560, 95)), 6.2: ((365, 188), (520, 168)), 6.4: ((395, 135), (520, 90)),
                    6.6: ((405, 110), (520, 85)), 6.8: ((400, 110), (520, 72)), 7.4: ((398, 104), (520, 66))}),
    "S6": (6, 10.0, {5.6: ((420, 160), (510, 95)), 5.8: ((345, 105), (420, 60)), 6.0: ((390, 60), (470, 10)),
                     6.2: ((420, 40), (500, -10)), 6.4: ((470, 10), (540, -40))}),
    "S7": (3, 11.0, {5.8: ((290, 150), (350, 110)), 6.0: ((305, 110), (375, 70)), 6.2: ((205, 170), (230, 60)),
                     6.4: ((290, 130), (410, 45)), 6.6: ((338, 108), (470, 45)), 6.8: ((350, 103), (480, 33)),
                     7.0: ((355, 98), (485, 28)), 7.4: ((358, 94), (490, 24))}),
    "S8": (1, 8.0, {6.3: ((-20, 122), (-150, 100)), 6.6: ((65, 118), (-60, 88)), 6.8: ((90, 113), (-40, 76)),
                    7.0: ((100, 111), (-32, 70)), 7.4: ((104, 109), (-28, 68))}),
}


def sky_swords():
    s = Scene("archer_ult_sky_swords", 2.75, "ArcherUltSkySwords")
    begin, fov = 4.67, 51.282
    mat = steel(s)
    for name, (kind, deep, keys) in SKY.items():
        times, places = [], []
        for v in sorted(keys):
            tip, hilt = keys[v]
            t = mul(ray(tip, fov), deep)
            h = mul(ray(hilt, fov), deep * (0.62 if deep < 10 else 0.8))
            times.append(v - begin)
            places.append(basis_text(*sword(t, h)))
        s.node(name, ["transform = " + places[0], "material_override = " + mat, "cast_shadow = 0", "extra_cull_margin = 50.0",
                      "visible = %s" % ("true" if times[0] <= 0 else "false"),
                      "instance_shader_parameters/made = 0.5", "instance_shader_parameters/shown = 1.0", "mesh = " + field(s, kind)])
        if times[0] < 0:   # the shot is cut in after this key: start on the way to the next one
            times[0] = times[0]
            times = [t if t >= 0 else 0.0 for t in times]
        s.track(name + ":transform", times, places)
        first, last = max(times[0], 0.0), times[-1]
        s.track(name + ":visible", [0.0, first, last], ["true" if first == 0 else "false", "true", "false"] if last < 2.6 else
                ["true" if first == 0 else "false", "true", "true"], 1) if first > 0 else \
            s.track(name + ":visible", [0.0, last], ["true", "false" if last < 2.6 else "true"], 1)
        s.track(name + ":instance_shader_parameters/made", [first, first + 0.35, first + 1.0, first + 1.5], ["0.5", "0.62", "0.82", "0.95"])
        s.track(name + ":instance_shader_parameters/shown", [first, max(last - 0.15, first), last], ["1.0", "1.0", "1.0" if last > 2.6 else "0.0"])
    q = quad(s)
    blue = s.material("blue", "archer_ult_bolt.gdshader", 2, bolt_share="0.0")
    flash = s.material("flash", "archer_ult_bolt.gdshader", 3, bolt=tex(s, "Eff_Lightning_303"))

    def card(name, mat_, a, b, wide, deep, times, strength):
        p, r = mul(ray(a, fov), deep), mul(ray(b, fov), deep)
        x, y = sub(r, p), None
        y = mul(norm(cross([0, 0, 1], x)), wide)
        s.node(name, ["transform = " + basis_text(x, y, [0, 0, 1], mul(add(p, r), 0.5)), "material_override = " + mat_, "cast_shadow = 0",
                      "extra_cull_margin = 50.0", "instance_shader_parameters/strength = 0.0", "mesh = " + q])
        s.track(name + ":instance_shader_parameters/strength", [v - begin for v in times], [num(k) for k in strength])
    card("Blue1", blue, (-60, 20), (150, 260), 5.5, 13, (4.67, 4.75, 4.9, 5.05), (1.5, 1.3, 0.7, 0))
    card("Bolt1", flash, (290, 230), (480, 140), 4.5, 9, (6.55, 6.6, 6.7, 6.78, 6.86, 6.95), (0, 1.0, 0.75, 0.9, 0.5, 0.15))
    card("Bolt2", flash, (250, 262), (480, 165), 4.0, 9, (6.9, 6.96, 7.1, 7.25, 7.4), (0, 0.9, 0.7, 0.8, 0.4))
    s.write()


def streaks():
    s = Scene("archer_ult_streaks", 2.75, "ArcherUltStreaks")
    rnd = random.Random(11)
    items = []
    for i in range(520):
        a, far = rnd.random() * math.tau, 3 + 25 * math.sqrt(rnd.random())
        blue = 1.0 if rnd.random() < 0.38 else 0.0
        items.append(rows([1, 0, 0], [0, 1, 0], [0, 0, 1], [math.sin(a) * far, 0, 11.5 + math.cos(a) * far]) +
                     [rnd.random(), rnd.uniform(0.7, 1.3), blue, rnd.uniform(0.5, 1.7)])
    s.many("Streaks", quad(s), s.material("light", "archer_ult_streak.gdshader", 1), items)
    s.write()


# ---------------------------------------------------------------- his arm comes down, swords fly past, a blade wipes the picture
SWEEP = {
    "A": (1, 5.0, {7.4: ((340, 185), (185, 140)), 7.6: ((430, 185), (250, 150)), 7.8: ((530, 200), (330, 162)), 8.15: ((760, 240), (520, 190))}),
    "B": (2, 5.4, {7.4: ((80, 50), (25, 27)), 7.6: ((155, 55), (70, 25)), 7.8: ((300, 100), (140, 45)), 8.15: ((600, 170), (380, 100))}),
    "C": (3, 7.5, {7.4: ((290, 95), (215, 70)), 7.6: ((360, 95), (270, 75)), 7.8: ((440, 102), (340, 80)), 8.15: ((600, 120), (480, 95))}),
    "D": (5, 8.0, {7.4: ((395, 45), (310, 30)), 7.6: ((475, 58), (395, 42)), 7.8: ((570, 74), (480, 56)), 8.15: ((760, 100), (660, 80))}),
    "E": (6, 7.0, {7.4: ((395, 135), (320, 113)), 7.6: ((475, 140), (392, 120)), 7.8: ((570, 150), (480, 130)), 8.15: ((760, 170), (660, 150))}),
    "F": (4, 5.2, {7.4: ((12, 106), (-90, 86)), 7.6: ((55, 108), (-60, 88)), 7.8: ((66, 116), (-50, 95)), 8.15: ((300, 150), (150, 110))}),
    "G": (1, 5.6, {7.4: ((-60, 30), (-160, 10)), 7.6: ((5, 46), (-90, 25)), 7.8: ((30, 58), (-70, 35)), 8.15: ((260, 90), (130, 60))}),
    "H": (3, 4.6, {7.4: ((240, -30), (130, -60)), 7.6: ((390, 5), (270, -22)), 7.8: ((500, 48), (362, 16)), 8.15: ((800, 120), (640, 70))}),
}


def sweep():
    s = Scene("archer_ult_sweep", 0.8, "ArcherUltSweep")
    begin, fov = 7.43, 46.13
    q = quad(s)
    clouds = s.material("clouds", "archer_ult_clouds.gdshader", -1, clouds=tex(s, "Eff_Aura_Cloud_004"),
                        places="PackedVector4Array(0.62, 0.22, 1.1, 0.75, 0, 0.3, 0.7, 0.8, 0.3, 0.38, 0.62, 1, 0.82, 0.62, 0.9, 0.6, "
                               "0.12, 0.92, 0.9, 0.7, 0.8, 1, 1, 0.6)",
                        kinds="PackedVector3Array(1, 0.5, 0.85, 0, 0.85, 0.9, 1, 1.35, 1, 0, 0.8, 0.95, 0, 1.6, 1, 0, 0.9, 1)")
    s.node("Clouds", ["material_override = " + clouds, "cast_shadow = 0", "extra_cull_margin = 16384.0", "mesh = " + q])
    s.clock("Clouds")
    s.track("Clouds:visible", [0.0, 0.7], ["true", "false"], 1)
    mat = steel(s, False, blue_light="0.5")
    trail = s.material("trail", "archer_ult_bolt.gdshader", 1, bolt_share="0.0", halo=col(0.05, 0.45, 1.0))
    for name, (kind, deep, keys) in SWEEP.items():
        times, places = [], []
        for v in sorted(keys):
            tip, hilt = keys[v]
            times.append(max(v - begin, 0.0))
            places.append(basis_text(*sword(mul(ray(tip, fov), deep), mul(ray(hilt, fov), deep * 1.05))))
        s.node(name, ["transform = " + places[0], "material_override = " + mat, "cast_shadow = 0", "extra_cull_margin = 50.0",
                      "mesh = " + field(s, kind)])
        s.track(name + ":transform", times, places)
        s.track(name + ":visible", [0.0, 0.7], ["true", "false"], 1)
        s.node("Trail", ["transform = " + basis_text([0, 0, 0.38], [0, 3.6, 0], [-1, 0, 0], [0.05, -0.2, 0]), "material_override = " + trail,
                         "cast_shadow = 0", "extra_cull_margin = 50.0", "instance_shader_parameters/strength = 0.45", "mesh = " + q], parent=name)
    wipe = s.material("wipe", "archer_ult_wipe.gdshader", 100, share="0.0")
    s.node("Wipe", ["material_override = " + wipe, "cast_shadow = 0", "extra_cull_margin = 16384.0", "mesh = " + q, "visible = false"])
    s.track("Wipe:material_override:shader_parameter/share", [0.0, 0.62, 0.79], ["0.0", "0.0", "1.0"])
    s.track("Wipe:visible", [0.0, 0.62, 0.79], ["false", "true", "false"], 1)
    s.write()


# ---------------------------------------------------------------- the rain of light on the enemies
def track():
    text = (ROOT / "content/presentation/camera/tracks/archer_ultimate.tres").read_text()
    out = {}
    for name in ("positions", "looks", "rolls", "fovs"):
        out[name] = [float(v) for v in re.search(name + r" = \w+\((.*?)\)", text).group(1).split(",")]
    return out


CAMERA = track()


def pose(second):
    f = max(0, min(int(round((second - 2.65) * 60)), len(CAMERA["fovs"]) - 1))
    p, l = CAMERA["positions"][f * 3:f * 3 + 3], CAMERA["looks"][f * 3:f * 3 + 3]
    ahead = norm([-l[0], l[1], -l[2]])
    right = norm(cross(ahead, [0, 1, 0]))
    up = cross(right, ahead)
    r = math.radians(CAMERA["rolls"][f])
    x = add(mul(right, math.cos(r)), mul(up, math.sin(r)))
    y = sub(mul(up, math.cos(r)), mul(right, math.sin(r)))
    return [-p[0], p[1], -p[2]], x, y, ahead, CAMERA["fovs"][f]


def into(second, px):
    eye, x, y, ahead, fov = pose(second)
    r = ray(px, fov)
    return eye, add(add(mul(x, r[0]), mul(y, r[1])), ahead)


def on_floor(second, px, near=3.5, far=15.0):
    eye, way = into(second, px)
    deep = -eye[1] / way[1] if way[1] < -0.001 else far
    deep = min(max(deep, near), far)
    at = add(eye, mul(way, deep))
    return [at[0], min(at[1], 0.0), at[2]], deep


BEAMS = [  # film second, foot, top (they go on past the edge), metres wide, seconds it stays
    (8.24, (265, 215), (0, 50), 0.5, 0.3), (8.24, (140, 225), (200, 0), 0.3, 0.25), (8.34, (195, 205), (60, 0), 0.22, 0.3),
    (8.36, (207, 215), (207, 0), 0.16, 0.3), (8.38, (275, 200), (330, 0), 0.75, 0.35), (8.4, (200, 215), (0, 130), 0.3, 0.3),
    (8.4, (180, 220), (465, 150), 0.35, 0.3), (8.52, (210, 220), (140, 0), 0.4, 0.3), (8.54, (400, 210), (170, 0), 0.85, 0.4),
    (8.56, (265, 180), (275, 0), 0.4, 0.35), (8.58, (340, 240), (465, 60), 0.95, 0.35), (8.6, (100, 225), (0, 60), 0.3, 0.3),
    (8.72, (240, 220), (30, 40), 0.6, 0.35), (8.74, (330, 200), (190, 0), 0.8, 0.4), (8.78, (330, 190), (400, 0), 0.4, 0.35),
    (8.8, (150, 215), (110, 0), 0.4, 0.3), (8.9, (30, 235), (100, 0), 0.7, 0.4), (8.92, (200, 220), (50, 20), 0.55, 0.4),
    (8.94, (235, 200), (235, 0), 0.8, 0.45), (8.96, (270, 180), (290, 0), 0.5, 0.4), (8.98, (300, 220), (440, 60), 0.5, 0.4),
    (9.08, (240, 200), (60, 0), 0.8, 0.4), (9.1, (240, 200), (420, 10), 0.8, 0.4), (9.12, (240, 200), (300, 0), 1.0, 0.4),
    (9.14, (240, 200), (150, 0), 0.9, 0.4),
]
PLANTED = [  # film second it lands, tip, hilt, model, buried share seen in the pixels
    (8.3, (450, 222), (440, 70), 1), (8.5, (95, 228), (105, 40), 2), (8.72, (50, 238), (50, 150), 3), (8.3, (30, 215), (28, 178), 5),
    (8.6, (385, 212), (400, 160), 5), (8.8, (425, 215), (415, 140), 6), (8.9, (130, 212), (122, 165), 1), (8.95, (345, 208), (338, 165), 4),
]


def rain():
    s = Scene("archer_ult_rain", 1.35, "ArcherUltRain")
    begin = 8.23
    rnd = random.Random(5)
    q = quad(s)
    items = []
    for v, foot, top, wide, stay in BEAMS:
        f, deep = on_floor(v, foot)
        eye, way = into(v, top)
        t = add(eye, mul(way, deep))
        up = mul(sub(t, f), 1.35)
        items.append(rows([wide, 0, 0], up, [0, 0, 1], f) + [v - begin, stay, rnd.random(), 0])
    s.many("Beams", q, s.material("beam", "archer_ult_beam.gdshader", 4), items)
    mat = steel(s, False)
    for i, (v, tip, hilt, kind) in enumerate(PLANTED):
        f, deep = on_floor(v, tip)
        eye, way = into(v, hilt)
        h = add(eye, mul(way, deep))
        f = add(f, mul(norm(sub(f, h)), 0.25))
        x, y, z, o = sword(f, h, eye)
        name = "P%d" % i
        lands = v - begin
        s.node(name, ["transform = " + basis_text(x, y, z, o), "material_override = " + mat, "cast_shadow = 0", "visible = false",
                      "extra_cull_margin = 50.0", "mesh = " + field(s, kind)])
        s.track(name + ":visible", [0.0, max(lands - 0.06, 0.001)], ["false", "true"], 1)
        s.track(name + ":transform", [max(lands - 0.06, 0.0), max(lands, 0.01)],
                [basis_text(x, y, z, sub(o, mul(norm(y), 7.0))), basis_text(x, y, z, o)])
    bursts = []
    for v, foot, *_ in BEAMS:
        f, deep = on_floor(v, foot)
        for k in range(2):
            size = deep * rnd.uniform(0.09, 0.18)
            at = add(f, [rnd.uniform(-0.5, 0.5) * size, size * rnd.uniform(0.15, 0.4), rnd.uniform(-0.3, 0.3)])
            bursts.append(rows([size, 0, 0], [0, 1, 0], [0, 0, 1], at) + [rnd.random(), v - begin + 0.04, rnd.uniform(0.28, 0.5), rnd.uniform(0.55, 1.0)])
    s.many("Bursts", q, s.material("burst", "archer_ult_puff.gdshader", 2, puffs=tex(s, "Eff_Smoke_10"), noise=tex(s, "Eff_Noise_106"),
                                   starts_at="1.0", white_hot=col(0.75, 0.98, 1), hot=col(0.05, 0.75, 1), warm=col(0.02, 0.25, 0.95),
                                   smoke=col(0.05, 0.08, 0.3), soft="0.45"), bursts)
    stones, sparks = [], []
    for v, foot, *_ in BEAMS:
        f, deep = on_floor(v, foot)
        for k in range(4):
            size = deep * rnd.uniform(0.012, 0.05)
            at = add(f, [rnd.uniform(-1, 1) * 0.6, 0.1, rnd.uniform(-1, 1) * 0.6])
            stones.append(rows([size, 0, 0], [0, size, 0], [0, 0, size], at) + [v - begin + 0.03, rnd.uniform(1, 3), rnd.uniform(1.0, 3.0), rnd.uniform(-8, 8)])
    rock = s.res("ArrayMesh", RES + "heavy_rock.obj")
    s.many("Rocks", rock, s.material("stone", "archer_ult_rock.gdshader", 0, glow=col(0.02, 0.3, 1.0)), stones)
    for k in range(120):
        a, speed = rnd.random() * math.tau, rnd.uniform(4, 14)
        way = norm([math.cos(a), rnd.uniform(0.2, 1.8), math.sin(a)])
        sparks.append(rows([1, 0, 0], [0, 1, 0], [0, 0, 1], mul(way, speed)) + [rnd.uniform(0.1, 1.0), rnd.uniform(0.25, 0.5), rnd.uniform(0.02, 0.05), rnd.random()])
    s.many("Sparks", q, s.material("spark", "archer_ult_spark.gdshader", 5, color_a=col(0.1, 0.9, 1), color_b=col(0.1, 0.3, 1)), sparks)
    pool = s.material("pool", "archer_ult_bolt.gdshader", 1, bolt_share="0.0", core=col(0.2, 0.75, 1.0), halo=col(0.03, 0.22, 1.0))
    s.node("Pool", ["transform = " + basis_text([34, 0, 0], [0, 0, -26], [0, 1, 0], [0, 0.03, 3]), "material_override = " + pool, "cast_shadow = 0",
                    "instance_shader_parameters/strength = 0.0", "mesh = " + q])
    s.track("Pool:instance_shader_parameters/strength", [0.0, 0.15, 0.6, 1.1], ["0.0", "0.05", "0.13", "0.28"])
    s.write()


def flare():
    s = Scene("archer_ult_flare", 0.85, "ArcherUltFlare")
    mat = s.material("glare", "archer_ult_flare.gdshader", 90, noise=tex(s, "Eff_Noise_106"), strength="0.0", warmth="0.0")
    s.node("Glare", ["material_override = " + mat, "cast_shadow = 0", "extra_cull_margin = 16384.0", "mesh = " + quad(s)])
    s.clock("Glare")
    s.track("Glare:material_override:shader_parameter/strength", [0, .2, .33, .47, .6, .72, .82], ["0.0", "0.35", "0.8", "1.0", "0.65", "0.3", "0.0"])
    s.track("Glare:material_override:shader_parameter/warmth", [0, .5, .68], ["0.0", "0.0", "1.0"])
    s.write()


def blast():
    s = Scene("archer_ult_blast", 0.9, "ArcherUltBlast")
    rnd = random.Random(23)
    q = quad(s)
    items = []

    def puff(x, y, z, size, start, life, heat):
        items.append(rows([size, 0, 0], [0, 1, 0], [0, 0, 1], [x, y, z]) + [rnd.random(), start, life, heat])
    for k in range(9):    # the dark column
        puff(rnd.uniform(-3.5, 3.5), 7 + k * 1.3, -3, rnd.uniform(6, 9), 0.05 + k * 0.02, rnd.uniform(1.6, 2.2), rnd.uniform(0.0, 0.3))
    for k in range(14):   # low smoke to both sides
        side = -1 if k % 2 else 1
        puff(side * rnd.uniform(6, 15), rnd.uniform(0.8, 3), rnd.uniform(-3, 2), rnd.uniform(4, 7), 0.02, rnd.uniform(1.4, 2.0), rnd.uniform(0.1, 0.5))
    for k in range(22):   # the ball of fire
        a = rnd.random() * math.pi
        far = rnd.uniform(0.35, 1.0)
        puff(math.cos(a) * 7.5 * far, 0.8 + math.sin(a) * 6.0 * far, rnd.uniform(-1, 2), rnd.uniform(4.0, 7.0), rnd.uniform(0, 0.06),
             rnd.uniform(1.1, 1.6), rnd.uniform(0.75, 1.0))
    for k in range(7):    # its white heart
        puff(rnd.uniform(-2.5, 2.5), rnd.uniform(1.2, 4), 2.5, rnd.uniform(3.5, 5.5), 0.0, rnd.uniform(0.8, 1.2), 1.25)
    s.many("Fire", q, s.material("fire", "archer_ult_puff.gdshader", 3, puffs=tex(s, "Eff_Smoke_10"), noise=tex(s, "Eff_Noise_106"), strength="1.25", white_from="0.85", cooling="1.1"), items)
    stones = []
    for k in range(110):
        a = rnd.random() * math.tau
        size = rnd.uniform(0.25, 0.9) if k % 9 else rnd.uniform(1.2, 2.2)
        far = rnd.uniform(1.0, 5.0)
        stones.append(rows([size, 0, 0], [0, size * 0.7, 0], [0, 0, size], [math.cos(a) * far, rnd.uniform(0.3, 1.5), math.sin(a) * far]) +
                      [0.0, rnd.uniform(4, 13), rnd.uniform(0.3, 1.6), rnd.uniform(-7, 7)])
    s.many("Rocks", s.res("ArrayMesh", RES + "heavy_rock.obj"), s.material("stone", "archer_ult_rock.gdshader", 0), stones)
    sparks = []
    for k in range(260):
        a = rnd.random() * math.tau
        way = norm([math.cos(a), rnd.uniform(0.0, 1.6), math.sin(a) * 0.6])
        sparks.append(rows([1, 0, 0], [0, 1, 0], [0, 0, 1], mul(way, rnd.uniform(14, 46))) +
                      [rnd.uniform(0, 0.08), rnd.uniform(0.4, 0.95), rnd.uniform(0.05, 0.14), 1.0 if k % 8 == 0 else rnd.uniform(0, 0.15)])
    s.many("Sparks", q, s.material("spark", "archer_ult_spark.gdshader", 5), sparks)
    s.write()


for build in (sky_swords, streaks, sweep, rain, flare, blast):
    build()
