#!/usr/bin/env python3
"""Writes the effect scenes of Archer's ultimate (assets/effects/archer/archer_ult_*.tscn).

Every sword is one of the six models taken from Star Rail (assets/props/blade_works/sword_field1-6.res) and stands where
Star Rail's own film shows it: the pixel places below were read off frames of 465 x 261.5 pixels, at the film second given.
Our second = film second - 1.40. The rain, the huge blade and the fire are ours; their moments are in pipeline/archer/ultimate/times.py
and their places are metres round the enemies (+Z towards the camera). Run: python3 tools/fx/make_archer_ult.py, then import."""
import math
import random
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "pipeline/archer/ultimate"))
from times import *  # the moments of the move, in game seconds
OUT = ROOT / "assets/effects/archer"
RES = "res://assets/effects/archer/"
W, H = 465.0, 261.5
SWORD_LONG = 1.68   # hilt end to tip of the models
GRIP = 0.18
HEROES_FROM_ENEMIES = (-9.9, 5.9)   # x and z: party_center less enemy_center of content/presentation/battle_presentation.tres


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
        self.begin = None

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
        self.clock_of(name + ":material_override:shader_parameter/t")

    def clock_of(self, path):
        """The effect's own time. With `begin` set it stands still while a wave holds the picture (HOLDS in times.py)."""
        times = [0.0, self.length]
        if self.begin is not None:
            for at, pictures in HOLDS:
                a = at + 1 / FPS - self.begin
                times += [v for v in (a, a + pictures / FPS, a + pictures / FPS + CATCH_UP) if 0 < v < self.length]
        times.sort()
        self.track(path, times, [num(v if self.begin is None else held(self.begin + v) - self.begin) for v in times])

    def many(self, name, mesh, material, items, clock=True):
        data = ", ".join(num(v) for item in items for v in item)
        m = self.sub("MultiMesh", "mm_" + name, ["transform_format = 1", "use_custom_data = true", "mesh = " + mesh,
                     "instance_count = %d" % len(items), "buffer = PackedFloat32Array(%s)" % data])
        self.node(name, ["material_override = " + material, "cast_shadow = 0", "extra_cull_margin = 400.0", "multimesh = " + m],
                  "MultiMeshInstance3D")
        if clock:
            self.clock(name)

    def turned(self):
        """An effect in the enemies' middle lies along the stage. This turns it so that +Z points to the heroes, where the camera is."""
        turn = math.atan2(HEROES_FROM_ENEMIES[0], HEROES_FROM_ENEMIES[1])
        inside = lambda n: not n.split(":")[0].split("/")[0].endswith("Layer")
        fixed = []
        for text in self.nodes:
            name, parent = re.search(r'name="(.*?)" type=".*?" parent="(.*?)"', text).groups()
            if inside(name if parent == "." else parent):
                text = text.replace('parent="%s"' % parent, 'parent="%s"' % ("Turn" if parent == "." else "Turn/" + parent), 1)
            fixed.append(text)
        self.nodes = []
        self.node("Turn", ["transform = " + basis_text([math.cos(turn), 0, -math.sin(turn)], [0, 1, 0], [math.sin(turn), 0, math.cos(turn)], [0, 0, 0])], "Node3D")
        self.nodes += fixed
        self.tracks = [(("Turn/" + p) if inside(p) else p, t, v, u) for p, t, v, u in self.tracks]
        return self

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


def steel(s, shell=True, ident="steel", **more):
    nxt = {}
    if shell:
        s.material("glass", "archer_ult_shell.gdshader", 1)
        nxt["next"] = 1
    lines = dict(paint=s.res("Texture2D", "res://assets/weapons/archer_field_swords/archer_field_swords_color.png"), **more)
    m = s.material(ident, "archer_ult_sword.gdshader", 0, **lines)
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


def shaking(rnd, times, places, tip, hilt, deep):
    """Keys for a hanging sword: it trembles from TREMBLE on, more and more, and drops along its own blade at DROP."""
    begin = SKY_CUT - 0.013
    start = max(TREMBLE - begin, times[-1] + 0.05 if times else 0.0)
    steps = int((DROP - begin - start) * 30)
    for k in range(steps + 1):
        amount = deep * 0.02 * (k / steps) ** 1.6
        d = [rnd.uniform(-1, 1) * amount for _ in range(3)]
        e = [rnd.uniform(-1, 1) * amount * 0.5 for _ in range(3)]
        times.append(start + k / 30)
        places.append(basis_text(*sword(add(tip, d), add(hilt, e))))
    way = norm(sub(tip, hilt))
    back, gone = mul(way, -0.05 * deep), mul(way, 2.6 * deep)
    for v, by in ((DROP - begin + 0.05, back), (DROP - begin + 0.17, gone)):   # drawn back a little, then away
        times.append(v)
        places.append(basis_text(*sword(add(tip, by), add(hilt, by))))


def host(s, mat):
    """A whole sky of swords behind the eight of Star Rail's film, all pointing at one spot far below."""
    rnd = random.Random(31)
    fov, spot, begin = 51.282, mul(ray((250, 215), 51.282), 70.0), SKY_CUT - 0.013
    for i in range(54):
        deep = rnd.uniform(16, 46)
        at = mul(ray((rnd.uniform(-10, 475), rnd.uniform(4, 128)), fov), deep)
        tip = add(at, mul(norm(sub(spot, at)), rnd.uniform(3.4, 5.6) * (0.75 + deep / 60)))
        first = rnd.uniform(4.45, 5.45) - begin
        times, places = [first], [basis_text(*sword(tip, at))]
        shaking(rnd, times, places, tip, at, deep)
        name = "Far%d" % i
        s.node(name, ["transform = " + places[0], "material_override = " + mat, "cast_shadow = 0", "extra_cull_margin = 50.0", "visible = false",
                      "instance_shader_parameters/made = 0.0", "instance_shader_parameters/shown = 1.0", "mesh = " + field(s, i % 6 + 1)])
        s.track(name + ":transform", times, places)
        s.track(name + ":visible", [0.0, first], ["false", "true"], 1)
        s.track(name + ":instance_shader_parameters/made", [first, first + 0.35], ["0.0", "1.0"])


def sky_swords():
    s = Scene("archer_ult_sky_swords", 2.75, "ArcherUltSkySwords")
    begin, fov = 4.67, 51.282
    rnd = random.Random(4)
    mat = steel(s)
    q = quad(s)
    trail = s.material("trail", "archer_ult_bolt.gdshader", 1, bolt_share="0.0", halo=col(0.05, 0.5, 1.0))
    flash = s.material("flash", "archer_ult_bolt.gdshader", 3, bolt=tex(s, "Eff_Lightning_303"), halo=col(0.05, 0.6, 1.0))
    for name, (kind, deep, keys) in SKY.items():
        times, places = [], []
        for v in sorted(keys):
            tip, hilt = keys[v]
            t = mul(ray(tip, fov), deep)
            h = mul(ray(hilt, fov), deep * (0.62 if deep < 10 else 0.8))
            times.append(v - begin)
            places.append(basis_text(*sword(t, h)))
        if times[-1] > 2.6:   # it hangs there to the end: shaking harder and harder, then it falls where it points
            times.pop(), places.pop()
            shaking(rnd, times, places, t, h, deep)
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
        # Light it leaves behind the hilt, and lightning crawling over the blade in short flashes.
        s.node("Trail", ["transform = " + basis_text([0, 0, 0.5], [0, 4.4, 0], [-1, 0, 0], [0.05, -1.2, 0]), "material_override = " + trail,
                         "cast_shadow = 0", "extra_cull_margin = 50.0", "instance_shader_parameters/strength = 0.6", "mesh = " + q], parent=name)
        for n, (up, turn) in enumerate(((0.75, 1.0), (0.1, -1.0))):
            s.node("Spark%d" % n, ["transform = " + basis_text([0, 1.5, 0], [0, 0, 0.75 * turn], [1, 0, 0], [0.09, up, 0.05 * turn]),
                                   "material_override = " + flash, "cast_shadow = 0", "extra_cull_margin = 50.0",
                                   "instance_shader_parameters/strength = 0.0", "mesh = " + q], parent=name)
            times, strength = [first], ["0.0"]
            v = first + rnd.uniform(0.02, 0.12)
            while v < min(last, 2.6):
                times += [v, v + 0.03, v + 0.09, v + 0.13]
                strength += ["0.0", num(rnd.uniform(0.8, 1.3)), num(rnd.uniform(0.4, 0.8)), "0.0"]
                v += rnd.uniform(0.16, 0.3)
            s.track("%s/Spark%d:instance_shader_parameters/strength" % (name, n), times, strength)

    def card(name, mat_, a, b, wide, deep, times, strength):
        p, r = mul(ray(a, fov), deep), mul(ray(b, fov), deep)
        x, y = sub(r, p), None
        y = mul(norm(cross([0, 0, 1], x)), wide)
        s.node(name, ["transform = " + basis_text(x, y, [0, 0, 1], mul(add(p, r), 0.5)), "material_override = " + mat_, "cast_shadow = 0",
                      "extra_cull_margin = 50.0", "instance_shader_parameters/strength = 0.0", "mesh = " + q])
        s.track(name + ":instance_shader_parameters/strength", [v - begin for v in times], [num(k) for k in strength])
    host(s, mat)
    card("Bolt1", flash, (290, 230), (480, 140), 4.5, 9, (6.55, 6.6, 6.7, 6.78, 6.86, 6.95), (0, 1.0, 0.75, 0.9, 0.5, 0.15))
    card("Bolt2", flash, (250, 262), (480, 165), 4.0, 9, (6.9, 6.96, 7.1, 7.25, 7.4), (0, 0.9, 0.7, 0.8, 0.4))
    s.write()


BELOW = [(60, 80), (250, 45), (335, 45), (425, 75), (445, 90), (470, 85), (620, 45), (715, 45), (570, 150), (450, 180), (95, 250), (205, 240), (175, 305), (405, 300), (612, 290), (40, 300),
         (230, 460), (340, 450), (425, 455), (45, 500), (-120, 160), (-230, 60), (-330, 240), (-180, 380), (-400, 90), (820, 130), (960, 220), (1100, 90), (860, 360), (1240, 300), (-60, 640), (560, 620), (300, 640), (1010, 560)]
NEARER = 0.65   # 1 - SMALL of pipeline/archer/ultimate/build.py: he and the ground round him are drawn this much nearer


def below():
    """The wasteland under the hanging swords: dark blades standing in the ground round him, where Star Rail's film shows them at 7.00 s."""
    begin, end = SKY_CUT, ARM
    s = Scene("archer_ult_below", end - begin, "ArcherUltBelow")
    dark = s.sub("StandardMaterial3D", "iron", ["shading_mode = 0", "disable_fog = true", "disable_receive_shadows = true", "cull_mode = 2", "albedo_color = " + col(0.075, 0.05, 0.05)])
    rnd = random.Random(9)
    ground = 0.0
    soft = s.material("soil", "archer_ult_bolt.gdshader", -1, bolt_share="0.0", core=col(0.0, 0.0, 0.0), halo=col(0.2, 0.125, 0.07))
    s.node("Soil", ["material_override = " + soft, "cast_shadow = 0", "extra_cull_margin = 50.0", "instance_shader_parameters/strength = 1.0", "mesh = " + quad(s)])
    soil = []
    times = [k * 0.05 for k in range(int((end - begin) / 0.05) + 1)] + [end - begin]
    views = [pose(begin + v + 1.4) for v in times]
    for eye, right, up, ahead, _ in views:   # the light patch of earth he stands on
        soil.append(basis_text([64, 0, 0], [0, 40, 0], [0, 0, 1], [dot(sub([0, 0, 0], eye), right) * 1.3, dot(sub([0, 0, 0], eye), up) * 1.3, -dot(sub([0, 0, 0], eye), ahead) * 1.3]))
    s.track("Soil:transform", times, soil)
    for i, (x, y) in enumerate(BELOW):
        eye, way = into(7.0, ((500 + x) * W / 1920, (480 + y) * H / 1080))
        foot = add(eye, mul(way, (ground - eye[1]) / way[1]))
        long = rnd.uniform(2.1, 3.4)
        top = add(foot, mul(norm([rnd.uniform(-0.3, 0.3), 1.0, rnd.uniform(-0.3, 0.3)]), long))
        places = []
        for eye, right, up, ahead, _ in views:
            seen = lambda p: [dot(sub(p, eye), right) * NEARER, dot(sub(p, eye), up) * NEARER, -dot(sub(p, eye), ahead) * NEARER]
            places.append(basis_text(*sword(seen(foot), seen(top))))
        s.node("Down%d" % i, ["transform = " + places[0], "material_override = " + dark, "cast_shadow = 0", "extra_cull_margin = 50.0", "mesh = " + field(s, i % 6 + 1)])
        s.track("Down%d:transform" % i, times, places)
    s.write()


def streaks():
    s = Scene("archer_ult_streaks", 2.75, "ArcherUltStreaks")
    rnd = random.Random(11)
    items = []
    for i in range(560):
        a, far = rnd.random() * math.tau, 3 + 25 * math.sqrt(rnd.random())
        blue = 1.0 if rnd.random() < 0.38 else 0.0
        items.append(rows([1, 0, 0], [0, 1, 0], [0, 0, 1], [math.sin(a) * far, 0, 11.5 + math.cos(a) * far]) +
                     [rnd.random(), rnd.uniform(0.8, 1.6), blue, rnd.uniform(0.8, 2.6)])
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
    "I": (2, 3.2, {7.4: ((700, 320), (980, 470)), 7.84: ((560, 215), (840, 400)), 7.95: ((300, 60), (590, 250)), 8.15: ((-60, -160), (230, 30))}),   # the one that flies past the lens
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
    mat = steel(s, False, contrast="0.9", shine="1.6", blue_light="0.4", outline="3.0", edge_light="1.6")
    trail = s.material("trail", "archer_ult_bolt.gdshader", 1, bolt_share="0.0", core=col(0.1, 0.9, 1.0), halo=col(0.0, 0.66, 1.0))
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
        s.node("Trail", ["transform = " + basis_text([0, 0, 0.34], [0, 2.8, 0], [-1, 0, 0], [0.05, -0.1, 0]), "material_override = " + trail,
                         "cast_shadow = 0", "extra_cull_margin = 50.0", "instance_shader_parameters/strength = 0.75", "mesh = " + q], parent=name)
    lamp(s, "Sunset", (-1.5, -0.5, -3.9), (1.0, 0.3, 0.0), 9.0, [(0.0, 0.7), (0.3, 1.0), (0.7, 1.0)])
    lamp(s, "Swords", (2.4, 0.4, -5.8), (0.05, 0.55, 1.0), 5.0, [(0.0, 0.3), (0.35, 1.0), (0.7, 1.0)])
    wipe = screen(s, "Wipe", "archer_ult_wipe.gdshader", share="0.0")
    s.track(wipe + ":material:shader_parameter/share", [0.0, 0.57, 0.8], ["0.0", "0.0", "1.0"])
    s.track(wipe + ":visible", [0.0, 0.57], ["false", "true"], 1)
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


def on_floor(second, px, near=0.5, far=15.0):
    eye, way = into(second, px)
    deep = -eye[1] / way[1] if way[1] < -0.001 else far
    deep = min(max(deep, near), far)
    at = add(eye, mul(way, deep))
    return [at[0], 0.02, at[2]], deep


def rock(size, tall, a, at):
    """A stone that flies the way `a` says (0 = right, half a turn = left, a quarter = towards the lens)."""
    return rows([math.cos(a) * size, 0, math.sin(a) * size], [0, tall, 0], [-math.sin(a) * size, 0, math.cos(a) * size], at)


def lamp(s, name, at, color, energy, keys, reach=9.0):
    s.node(name, ["transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %s)" % ", ".join(num(v) for v in at), "light_color = " + col(*color),
                  "light_energy = 0.0", "omni_range = %s" % num(reach)], "OmniLight3D")
    s.track(name + ":light_energy", [v for v, _ in keys], [num(energy * k) for _, k in keys])


def lights():
    """Orange from the burning sky on one side of him, blue from his own magic on the other, until the camera leaves him."""
    s = Scene("archer_ult_lights", SKY_CUT - FULL, "ArcherUltLights")
    dome, end = FACE_ENDS - FULL, SKY_CUT - FULL
    lamp(s, "Orange", (1.3, 2.0, -1.3), (1.0, 0.42, 0.1), 5.0, [(0.0, 0.0), (0.35, 0.15), (dome - 0.02, 0.25), (dome, 1.0), (end, 1.0)])
    lamp(s, "Blue", (-1.3, 1.6, -1.0), (0.1, 0.45, 1.0), 5.0, [(0.0, 0.3), (0.35, 0.3), (dome - 0.02, 0.4), (dome, 1.3), (end, 0.9)])
    s.write()


# ---------------------------------------------------------------- the rain: three waves, each bigger, all of it meeting at the enemy
def beam(rnd, lands, foot, side, back, long, wide, stay):
    """One falling sword: the second it lands, where, how far it leans to the right and away from the lens (0 = straight down)."""
    return dict(at=lands, foot=foot, up=mul(norm([side, 1.0, -back]), long), wide=wide, stay=stay, seed=rnd.random())


def ring(rnd, near, far):
    """A place round the enemy, never between him and the lens."""
    a, r = rnd.uniform(-0.12, 1.12) * math.pi, rnd.uniform(near, far)
    return [math.cos(a) * r, 0.02, -math.sin(a) * r]


def fall(name, begin, length, beams, seed):
    s = Scene("archer_ult_" + name, length, "ArcherUltRain")
    s.begin = begin
    rnd = random.Random(seed)
    q, noise = quad(s), tex(s, "Eff_Noise_106")
    s.many("Beams", q, s.material("beam", "archer_ult_beam.gdshader", 4, noise=noise, brightness="3.2", core=col(0.72, 1.0, 1.0), sheath=col(0.0, 0.86, 1.0), haze=col(0.0, 0.62, 1.0)),
           [rows([b["wide"], 0, 0], b["up"], [0, 0, 1], b["foot"]) + [b["at"] - begin, b["stay"], b["seed"], b.get("fan", 0)] for b in beams])
    mat = steel(s, False, contrast="0.9", shine="1.0", blue_light="0.4", outline="1.6")
    dim = steel(s, False, "dim", contrast="0.42", shine="0.4", blue_light="0.1", outline="0.7", engraving="0.0")
    eye = [0.35, 0.25, 11.0]
    for i, (x, z, long, lean) in enumerate(PLANTED):   # big blades already standing in the ground near the lens: they give the picture its depth
        tip = [x, -0.35, z]
        s.node("Planted%d" % i, ["transform = " + basis_text(*sword(tip, add(tip, mul(norm([lean, 1.0, -0.12]), long)), eye)), "material_override = " + dim,
                                 "cast_shadow = 0", "extra_cull_margin = 50.0", "mesh = " + field(s, (i * 2) % 6 + 1)])
    beams = [b for b in beams if "fan" not in b]
    for i, b in enumerate(beams):   # the sword at the head of each beam; those round the enemy stay in the ground
        far = math.hypot(b["foot"][0], b["foot"][2])
        way, long = norm(b["up"]), rnd.uniform(1.7, 2.5)
        down = add(b["foot"], mul(way, -0.22 * long))
        x, y, z, o = sword(down, add(down, mul(way, long)), eye)
        lands, name_ = max(b["at"] - begin, 0.06), "H%d" % i
        s.node(name_, ["transform = " + basis_text(x, y, z, o), "material_override = " + mat, "cast_shadow = 0", "visible = false",
                       "extra_cull_margin = 50.0", "mesh = " + field(s, i % 6 + 1)])
        s.track(name_ + ":transform", [lands - 0.05, lands, lands + 0.03, lands + 0.07], [basis_text(x, y, z, add(o, mul(way, 8.0)))] + [basis_text(x, y, z, add(o, d)) for d in ([0, 0, 0], [0.04, 0.02, 0], [0, 0, 0])])
        s.track(name_ + ":visible", [0.0, lands - 0.05] + ([lands + 0.14] if far < 0.9 else []), ["false", "true"] + (["false"] if far < 0.9 else []), 1)
    crowns, mist, stones = [], [], []
    for b in beams:
        lands, foot = b["at"] - begin, b["foot"]
        size = min(b["wide"] * rnd.uniform(1.5, 2.1), 7.0)
        crowns.append(rows([size, 0, 0], [0, size * rnd.uniform(0.4, 0.7), 0], [0, 0, 1], foot) + [lands, rnd.uniform(0.18, 0.28), rnd.random(), 0])
        cloud = rnd.uniform(5.0, 9.0)
        mist.append(rows([cloud, 0, 0], [0, cloud * 0.4, 0], [0, 0, 1], add(foot, [0, cloud * 0.08, -0.6])) + [lands, rnd.uniform(0.6, 1.0), rnd.random(), rnd.uniform(0.6, 1.0)])
        for _ in range(2):   # the glaring splash of dust
            cloud = b["wide"] * rnd.uniform(0.5, 0.8)
            mist.append(rows([cloud, 0, 0], [0, cloud * rnd.uniform(0.45, 0.75), 0], [0, 0, 1], add(foot, [rnd.uniform(-0.7, 0.7), cloud * 0.12, 0.1])) + [lands, rnd.uniform(0.2, 0.4), rnd.random(), 2.0])
        for _ in range(5):
            size = rnd.uniform(0.1, 0.45)
            stones.append(rock(size, size, rnd.random() * math.tau, add(foot, [rnd.uniform(-0.5, 0.5), 0.1, rnd.uniform(-0.5, 0.5)])) + [lands + 0.01, rnd.uniform(1.5, 5), rnd.uniform(1.0, 3.0), rnd.uniform(-8, 8)])
    s.many("Mist", q, s.material("mist", "archer_ult_mist.gdshader", 2, noise=noise), mist)
    s.many("Crowns", q, s.material("crown", "archer_ult_crown.gdshader", 5), crowns)
    s.many("Rocks", s.res("ArrayMesh", RES + "heavy_rock.obj"), s.material("stone", "archer_ult_rock.gdshader", 0, glow=col(0.02, 0.3, 1.0)), stones)
    sparks = []
    for b in beams:
        for _ in range(6):
            a = rnd.random() * math.tau
            way = norm([math.cos(a), rnd.uniform(0.3, 1.8), math.sin(a)])
            sparks.append(rows([1, 0, 0], [0, 1, 0], [0, 0, 1], mul(way, rnd.uniform(3, 9))) + [b["at"] - begin, rnd.uniform(0.2, 0.45), rnd.uniform(0.02, 0.05), rnd.random()])
    s.many("Sparks", q, s.material("spark", "archer_ult_spark.gdshader", 5, color_a=col(0.1, 0.9, 1), color_b=col(0.1, 0.3, 1)), sparks)
    return s


PLANTED = [(2.9, 5.0, 3.2, -0.42), (-3.3, 3.8, 2.8, 0.14), (4.8, 0.8, 3.0, 0.3), (-5.4, -0.6, 2.8, -0.35)]   # x, z, length, lean
FULL_WIDE = 3.2     # metres: the blades of a wave; the one that lands on the beat is wider
SINGLES = [(HIT1 - 0.215, -44, 2.6, (-0.6, -1.4)), (HIT1 - 0.15, 24, 2.6, (2.6, -2.2)), (HIT1 - 0.095, -72, 2.8, (-1.8, 1.6)), (HIT1 - 0.045, 52, 2.8, (-3.2, -1.2)), (HIT1, 16, 4.0, (0.1, -0.4))]
BETWEEN = [(HIT1 + 0.10, -58, 2.6, (3.0, -1.2)), (HIT1 + 0.165, 62, 2.6, (-2.6, 0.6)), (WAVE2 + 0.13, -76, 3.0, (-1.0, 2.2)), (WAVE2 + 0.20, 60, 3.0, (-3.4, -0.8)), (WAVE2 + 0.27, -33, 2.8, (2.6, -1.6))]
TAIL = [(WAVE3 + 0.115, 42, 3.2, (0.5, -0.5))]


def single(rnd, at, degrees, wide, foot, stay=0.17):
    """A blade that comes down `degrees` from upright, from the right when positive."""
    return beam(rnd, at, [foot[0], 0.02, foot[1]], math.tan(math.radians(degrees)), rnd.uniform(0.05, 0.3), 24, wide, stay)


def bursts():
    """How bright each blow lights the air: (when, how much)."""
    small = [(at, 0.34 + 0.02 * i) for i, (at, *_) in enumerate(SINGLES[:-1])] + [(at, 0.42) for at, *_ in BETWEEN]
    return small + [(HIT1, 0.55), (WAVE2, 0.8), (WAVE3, 1.15), (TAIL[0][0], 0.95)]


def lit_air(s, begin, end):
    """Every blow lights the whole picture for a few pictures; between them it stays blue-grey, never black."""
    lines = screen(s, "Lines", "archer_ult_lines.gdshader", noise=tex(s, "Eff_Noise_106"), strength="0.0")
    s.clock_of(lines + ":material:shader_parameter/t")
    s.track(lines + ":visible", [0.0, end - begin], ["true", "false"], 1)
    times = [k / FPS for k in range(int((end - begin) * FPS) + 1)]

    def air(v):
        base = 0.26 if v < HUSH else max(0.26 - (v - HUSH) * 0.9, 0.08)
        blow = max([p * math.exp(-max(held(v) - at, 0.0) / (0.05 if at < WAVE3 else 0.09)) for at, p in bursts() if v >= at - 0.002] or [0.0])
        return max(base * min((v - ENEMY + 0.06) / 0.05, 1.0), blow)
    s.track(lines + ":material:shader_parameter/air", times, [num(air(begin + v)) for v in times])

    def drawn(v):
        blow = max([p * math.exp(-max(held(v) - at, 0.0) / 0.04) for at, p in ((HIT1, 0.12), (WAVE2, 0.25), (WAVE3, 0.45)) if v >= at - 0.002] or [0.0])
        return blow if v < FALL - 0.01 else 1.3
    s.track(lines + ":material:shader_parameter/strength", times, [num(drawn(begin + v)) for v in times])


def rain_first():
    """Wave one: five fast single blades, a beat apart; the last one is hit one."""
    rnd = random.Random(3)
    begin = ENEMY - 0.06
    s = fall("rain_first", begin, HIT2 - ENEMY + 0.3, [single(rnd, *blade_) for blade_ in SINGLES], 5)
    lit_air(s, begin, HIT1)
    s.turned().write()


def rain():
    """Wave two is a volley from both sides, wave three comes from everywhere at once. Few thick blades that cross, each volley landing in
    two or three pictures, and single ones between so that the picture never goes empty. Pale shafts open out of him at the end."""
    rnd = random.Random(12)
    beams = [single(rnd, *blade_) for blade_ in BETWEEN + TAIL]
    beams.append(single(rnd, WAVE2, -24, 4.8, (0.0, -0.4), 0.2))
    for i, degrees in enumerate((50, -56, 18, 70, -72, -4)):
        beams.append(single(rnd, WAVE2 - 0.025 + 0.05 * i / 5, degrees, FULL_WIDE * rnd.uniform(0.65, 0.95), ((-3.4, 2.9, 1.5, -1.4, 0.4, -2.3)[i] + rnd.uniform(-0.3, 0.3), (-1.4, -0.6, -2.2, 1.4, 2.0, -1.8)[i]), rnd.uniform(0.15, 0.2)))
    beams.append(single(rnd, WAVE3, 24, 6.2, (0.0, -0.4), 0.24))
    for i in range(11):   # the lean goes from flat on the left to flat on the right; a third hits him, the others cross over the middle
        degrees = -78 + 156 * ((i * 4) % 11) / 10
        beams.append(single(rnd, WAVE3 - 0.035 + 0.07 * i / 10, degrees, FULL_WIDE * rnd.uniform(0.7, 1.15), ((rnd.uniform(-0.5, 0.5) if i % 3 == 0 else -4.2 * degrees / 78 + rnd.uniform(-0.8, 0.8)), rnd.uniform(-1.8, 1.2)), rnd.uniform(0.15, 0.2)))
    for degrees, wide, bright in ((-66, 3.4, 0.7), (-31, 3.0, 0.9), (8, 5.0, 1.0), (35, 3.0, 0.9), (64, 3.4, 0.7)):
        b = single(rnd, WAVE3 + 0.10, degrees, wide, (0.0, -0.9), 0.36)
        b["up"] = mul(b["up"], 0.6)
        b["fan"] = bright
        beams.append(b)
    s = fall("rain", HIT1, HIT2 - HIT1 + 0.3, beams, 6)
    pool = s.material("pool", "archer_ult_bolt.gdshader", 1, bolt_share="0.0", core=col(0.2, 0.75, 1.0), halo=col(0.0, 0.42, 1.0))
    s.node("Pool", ["transform = " + basis_text([24, 0, 0], [0, 0, -18], [0, 1, 0], [0, 0.03, 0]), "material_override = " + pool, "cast_shadow = 0",
                    "instance_shader_parameters/strength = 0.0", "mesh = " + "SubResource(\"quad\")"])
    keys = [(HIT1, 0.35), (HIT1 + 0.1, 0.1), (WAVE2 - 0.017, 0.1), (WAVE2, 0.6), (WAVE2 + 0.08, 0.5), (WAVE2 + 0.2, 0.12), (WAVE3 - 0.017, 0.12), (WAVE3, 1.0), (WAVE3 + 0.12, 0.8), (HUSH + 0.2, 0.05)]
    s.track("Pool:instance_shader_parameters/strength", [v - HIT1 for v, _ in keys], [num(k) for _, k in keys])
    lit_air(s, HIT1, HIT2)
    s.turned().write()


# ---------------------------------------------------------------- the huge last blade
def blade():
    """It hangs over the picture through the silence with only its point showing, lets go, and stays standing in the fire."""
    begin = HUSH - 0.05
    s = Scene("archer_ult_blade", HOME - begin + 0.2, "ArcherUltBlade")
    rnd = random.Random(2)
    way, long = norm([0.30, 1.0, -0.22]), 15.0
    down = [0.25, -1.3, -1.3]
    x, y, z, o = sword(down, add(down, mul(way, long)), [0.37, 0.2, 13.6])
    mat = steel(s, False, blue_light="0.6", outline="3.0")
    x, z = mul(x, 2.1), mul(z, 2.1)   # broad: a slab, not a needle
    times, places = [0.0], [basis_text(x, y, z, add(o, mul(way, 11.5)))]
    for k in range(7):
        v = HUSH - begin + 0.03 + k / 30
        if v < FALL - begin - 0.01:
            times.append(v)
            places.append(basis_text(x, y, z, add(add(o, mul(way, 8.9 - 0.06 * k)), [rnd.uniform(-1, 1) * 0.012 * k for _ in range(3)])))
    times += [FALL - begin, FALL - begin + 0.05, HIT2 - begin]
    places += [basis_text(x, y, z, add(o, mul(way, k))) for k in (8.7, 5.6, 0.0)]
    s.node("Blade", ["transform = " + places[0], "material_override = " + mat, "cast_shadow = 0", "extra_cull_margin = 60.0", "mesh = " + field(s, 2)])
    s.track("Blade:transform", times, places)
    s.track("Blade:visible", [0.0, FIRE + 0.05 - begin], ["true", "false"], 1)   # the glare takes it; Star Rail's fire stands alone
    trail = s.material("trail", "archer_ult_bolt.gdshader", 1, bolt_share="0.0", halo=col(0.05, 0.5, 1.0))
    s.node("Trail", ["transform = " + basis_text([0, 0, 0.7], [0, 3.4, 0], [-1, 0, 0], [0.05, 0.4, 0]), "material_override = " + trail, "cast_shadow = 0",
                     "extra_cull_margin = 60.0", "instance_shader_parameters/strength = 0.0", "mesh = " + quad(s)], parent="Blade")
    s.track("Blade/Trail:instance_shader_parameters/strength", [0.0, FALL - begin - 0.05, FALL - begin + 0.02, HIT2 - begin, HIT2 - begin + 0.2], ["0.12", "0.35", "1.6", "1.6", "0.0"])
    lamp(s, "Gleam", (0.6, 5.0, 2.0), (0.35, 0.7, 1.0), 6.0, [(0.0, 0.0), (0.1, 0.5), (FALL - begin, 0.8), (HIT2 - begin, 1.4), (HIT2 - begin + 0.2, 0.0)], 12.0)
    s.turned().write()


def screen(s, name, shader, **values):
    """A drawing over the whole picture, over the scene and under the battle display."""
    mat = s.material(name.lower(), shader, 0, **values)
    s.subs[-1] = s.subs[-1].replace("render_priority = 0\n", "")
    s.node(name + "Layer", ["layer = -1"], "CanvasLayer")
    s.node(name, ["material = " + mat, "anchors_preset = 15", "anchor_right = 1.0", "anchor_bottom = 1.0", "mouse_filter = 2", "visible = false"],
           "ColorRect", name + "Layer")
    return name + "Layer/" + name


def flare():
    """The last blow: black, white, black (three or four pictures each), then the glare the fire grows out of. Second 0 is hit two."""
    s = Scene("archer_ult_flare", 0.5, "ArcherUltFlare")
    glare = screen(s, "Glare", "archer_ult_flare.gdshader", noise=tex(s, "Eff_Noise_106"), stage="1.0")
    s.track(glare + ":visible", [0.0, 0.42], ["true", "false"], 1)
    s.track(glare + ":material:shader_parameter/stage", [0.0, 0.034, 0.05, 0.084], ["1.0", "2.0", "3.0", "4.0"], 1)
    s.track(glare + ":material:shader_parameter/left", [0.0, 0.16, 0.3], ["1.0", "1.0", "0.0"])
    s.write()


def blink():
    """A blink of black that hides the way back to the arena."""
    s = Scene("archer_ult_blink", 0.34, "ArcherUltBlink")
    dark = screen(s, "Dark", "archer_ult_blink.gdshader", share="0.0")
    s.track(dark + ":visible", [0.0, 0.34], ["true", "false"], 1)
    s.track(dark + ":material:shader_parameter/share", [0.0, 0.12, 0.17, 0.34], ["0.0", "1.0", "1.0", "0.0"])
    s.write()


def puff(rnd, x, y, z, size, start, life, heat):
    return rows([size, 0, 0], [0, 1, 0], [0, 0, 1], [x, y, z]) + [rnd.random(), start, life, heat]


def blast():
    """One ball of fire (one drawing), black rocks and sparks in front of it, a dark ring and a column of smoke behind it."""
    length = HOME - FIRE + 0.1
    s = Scene("archer_ult_blast", length, "ArcherUltBlast")
    rnd = random.Random(23)
    q = quad(s)
    noise = tex(s, "Eff_Noise_106")
    s.many("Smoke", q, s.material("smoke", "archer_ult_blast_smoke.gdshader", 0, noise=noise), [rows([1, 0, 0], [0, 1, 0], [0, 0, 1], [0, 0, 0]) + [0, 0, 0, 0]])
    s.node("Ball", ["transform = " + basis_text([46, 0, 0], [0, 32, 0], [0, 0, 1], [0, 12.0, -1.0]), "cast_shadow = 0", "extra_cull_margin = 50.0", "mesh = " + q,
                    "material_override = " + s.material("ball", "archer_ult_fireball.gdshader", 2, noise=noise)])
    s.clock("Ball")
    column = s.material("column", "archer_ult_bolt.gdshader", 1, bolt_share="0.0", core=col(0.8, 1, 1), halo=col(0.0, 0.6, 1.0))
    s.node("Column", ["transform = " + basis_text([6, 0, 0], [0, 44, 0], [0, 0, 1], [0, 5, -4]), "material_override = " + column, "cast_shadow = 0",
                      "extra_cull_margin = 50.0", "instance_shader_parameters/strength = 0.0", "mesh = " + q])
    s.track("Column:instance_shader_parameters/strength", [0.0, 0.06, 0.14, 0.32], ["0.3", "1.2", "1.0", "0.0"])
    glow = s.material("glow", "archer_ult_bolt.gdshader", 1, bolt_share="0.0", core=col(1.0, 0.6, 0.2), halo=col(0.8, 0.34, 0.06))
    s.node("Glow", ["transform = " + basis_text([60, 0, 0], [0, 0, -44], [0, 1, 0], [0, 0.04, 0]), "material_override = " + glow, "cast_shadow = 0",
                    "instance_shader_parameters/strength = 0.0", "mesh = " + q])
    s.track("Glow:instance_shader_parameters/strength", [0.0, 0.1, 0.5, length], ["0.0", "0.7", "0.45", "0.2"])
    items = []
    for k in range(16):   # fire bursts out to both sides first
        side = -1 if k % 2 else 1
        items.append(puff(rnd, side * rnd.uniform(6, 15), rnd.uniform(0, 3), rnd.uniform(-2, 1), rnd.uniform(2.6, 4.6), rnd.uniform(0.0, 0.06), rnd.uniform(0.35, 0.55), rnd.uniform(0.75, 1.1)))
    s.many("Fire", q, s.material("fire", "archer_ult_puff.gdshader", 1, puffs=tex(s, "Eff_Smoke_10"), noise=noise, strength="1.25", white_from="0.85", cooling="1.1"), items)
    stones = []
    for k in range(190):   # in front of the fire, or it swallows them
        a = rnd.uniform(-0.15, 0.36) * math.pi   # to the sides: the heart of the fire stays free
        a = rnd.uniform(0.3, 0.7) * math.pi if k % 7 == 0 else a if k % 2 else math.pi - a
        size = rnd.uniform(0.25, 0.85) if k % 9 else rnd.uniform(1.1, 1.7)
        far = rnd.uniform(2.0, 8.0)
        stones.append(rock(size, size * 0.7, a, [math.cos(a) * far, rnd.uniform(0.3, 1.5), math.sin(a) * far]) + [0.0, rnd.uniform(4, 20), rnd.uniform(0.3, 1.2), rnd.uniform(-7, 7)])
    s.many("Rocks", s.res("ArrayMesh", RES + "heavy_rock.obj"), s.material("stone", "archer_ult_rock.gdshader", 0, stone=col(0.16, 0.035, 0.02)), stones)
    sparks = []
    for k in range(260):
        a = rnd.random() * math.tau
        way = norm([math.cos(a), rnd.uniform(0.0, 1.6), math.sin(a) * 0.6])
        sparks.append(rows([1, 0, 0], [0, 1, 0], [0, 0, 1], mul(way, rnd.uniform(14, 46))) + [rnd.uniform(0, 0.3), rnd.uniform(0.4, 0.95), rnd.uniform(0.05, 0.14), 1.0 if k % 8 == 0 else rnd.uniform(0, 0.15)])
    s.many("Sparks", q, s.material("spark", "archer_ult_spark.gdshader", 5), sparks)
    s.turned().write()


def after():
    """Smoke that still hangs over the enemy in the arena, and thins out."""
    s = Scene("archer_ult_after", 1.1, "ArcherUltAfter")
    rnd = random.Random(8)
    items = [puff(rnd, rnd.uniform(-2.6, 2.6), rnd.uniform(0.3, 2.6), rnd.uniform(-1.5, 0.5), rnd.uniform(1.8, 3.2), rnd.uniform(-0.45, -0.25), rnd.uniform(0.8, 1.4), -0.7) for _ in range(12)]
    s.many("Smoke", quad(s), s.material("fire", "archer_ult_puff.gdshader", 1, puffs=tex(s, "Eff_Smoke_10"), noise=tex(s, "Eff_Noise_106")), items)
    s.write()


for build in (sky_swords, below, streaks, sweep, lights, rain_first, rain, blade, flare, blink, blast, after):
    build()
