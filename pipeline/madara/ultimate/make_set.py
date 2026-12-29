"""Writes the scenery of Madara's ultimate, with the cameras that stand in it: content/presentation/stage_sets/madara_tengai.tscn

  python3 pipeline/madara/ultimate/make_set.py        (build.py runs it too)

Every shot is one state of the set, and inside it everything is told as "where it is at game second t". Each shot has its
own size and place for the rocks: nobody sees that across a cut, and the anime does the same. The rocks and the cloud deck
are the scenes in assets/effects/madara/meteor/. Look: shot-table.md.

Places are metres: 0,0,0 = the floor in the middle of the enemies, +Z towards Madara (about 11.5 away), +X = the
right of the picture seen from behind him.
"""
import math
import os
import random

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = os.path.join(ROOT, "content", "presentation", "stage_sets", "madara_tengai.tscn")

HIT1, HIT2 = 7.15, 13.45  # the first rock lands; the second drives it into them
LANDS = 12.45        # the two rocks touch
SHOTS = {"sign": (1.10, 2.60), "tilt": (2.60, 6.60), "land": (6.60, 8.10), "face": (8.10, 9.90), "second": (9.90, 11.70),
         "gap": (11.70, 12.25), "crack": (12.25, LANDS), "seam": (LANDS, HIT2), "crash": (HIT2, 14.85), "dust": (14.85, 16.00)}
STEP = 0.05         # seconds between two looks at a track; straight stretches are dropped again


# ---------------------------------------------------------------- small maths

def clamp(t, a=0.0, b=1.0):
    return max(a, min(b, t))


def lerp(a, b, t):
    if isinstance(a, tuple):
        return tuple(lerp(x, y, t) for x, y in zip(a, b))
    return a + (b - a) * t


def smooth(t):
    t = clamp(t)
    return t * t * (3 - 2 * t)


def out_(t):
    return 1 - (1 - clamp(t)) ** 3


def keys(f, points, ease=None):
    """points: [(frame, value)] -> the value at f."""
    if f <= points[0][0]:
        return points[0][1]
    for (a, u), (b, v) in zip(points, points[1:]):
        if f <= b:
            t = (f - a) / (b - a)
            return lerp(u, v, ease(t) if ease else t)
    return points[-1][1]


def num(x):
    s = ("%.3f" % x).rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def vec(v):
    return "Vector3(%s)" % ", ".join(num(x) for x in v)


def colour(c):
    return "Color(%s)" % ", ".join(num(x) for x in (tuple(c) + (1.0,))[:4])


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def add(*vs):
    return tuple(sum(x) for x in zip(*vs))


def mul(a, s):
    return tuple(x * s for x in a)


def norm(a):
    d = math.sqrt(sum(x * x for x in a)) or 1.0
    return mul(a, 1 / d)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def basis(x, y, z, at):
    return "Transform3D(%s)" % ", ".join(num(n) for n in (x[0], y[0], z[0], x[1], y[1], z[1], x[2], y[2], z[2]) + tuple(at))


def looking(at, to):
    z = norm(sub(at, to))
    x = norm(cross((0, 1, 0), z))
    return basis(x, cross(z, x), z, at)


def up_along(way, at=(0, 0, 0)):
    """A transform whose +Y points along `way`."""
    y = norm(way)
    x = norm(cross(y, (0, 0, 1)))
    return basis(x, y, cross(x, y), at)


# ---------------------------------------------------------------- the scene

FILES, SUBS, NODES, TRACKS = [], [], [], []
MADARA = "res://assets/props/madara/"
METEOR = "res://assets/effects/madara/meteor/"
SKY_RADIUS = 520.0      # beyond the arena's backdrop and both meteors


def resource(kind, ident, **props):
    SUBS.append('[sub_resource type="%s" id="%s"]\n%s\n' % (kind, ident, "\n".join("%s = %s" % p for p in props.items())))
    return 'SubResource("%s")' % ident


def paint(ident, albedo, add_=False, see=False, texture=None, billboard=False, verts=True, both=False, priority=0):
    props = {"disable_fog": "true", "shading_mode": "0"}
    if add_ or see:
        props["transparency"] = "1"
    if add_:
        props["blend_mode"] = "1"
    if both or add_:
        props["cull_mode"] = "2"
    if verts:
        props["vertex_color_use_as_albedo"] = "true"
    props["albedo_color"] = colour(albedo)
    if texture:
        props["albedo_texture"] = texture
    if billboard:
        props["billboard_mode"] = "1"
        props["billboard_keep_scale"] = "true"
    if priority:
        props["render_priority"] = str(priority)
    return resource("StandardMaterial3D", ident, **props)


def texture(name):
    ident = "tex_" + name.split(".")[0]
    FILES.append('[ext_resource type="Texture2D" path="%s%s" id="%s"]\n' % (MADARA, name, ident))
    return 'ExtResource("%s")' % ident


def shader(ident, name, priority=0, **params):
    """A material with the shader METEOR/<name>.gdshader, or MADARA/meteor_<name>. params: the uniforms that differ from the shader's own."""
    code = "shader_" + name
    path = METEOR + name if os.path.exists(os.path.join(ROOT, METEOR[6:], name + ".gdshader")) else MADARA + "meteor_" + name
    line = '[ext_resource type="Shader" path="%s.gdshader" id="%s"]\n' % (path, code)
    if line not in FILES:
        FILES.append(line)
    props = {"shader": 'ExtResource("%s")' % code}
    if priority:
        props["render_priority"] = str(priority)
    for key, value in params.items():
        props["shader_parameter/" + key] = value
    return resource("ShaderMaterial", ident, **props)


def radial(ident, stops):
    """A round soft picture: [(share from the middle, rgba)]."""
    g = resource("Gradient", "g_" + ident, offsets="PackedFloat32Array(%s)" % ", ".join(num(s) for s, _ in stops),
                 colors="PackedColorArray(%s)" % ", ".join(num(x) for _, c in stops for x in c))
    return resource("GradientTexture2D", "t_" + ident, gradient=g, width="256", height="256", fill="1",
                    fill_from="Vector2(0.5, 0.5)", fill_to="Vector2(1, 0.5)")


def node(name, kind, parent, **props):
    head = '[node name="%s" type="%s" parent="%s"]' % (name, kind, parent)
    NODES.append("\n".join([head] + ["%s = %s" % p for p in props.items()]) + "\n")
    return name if parent == "." else parent + "/" + name


SMALL = set()       # tracks where a small step shows: shares from 0 to 1 and the turning of the cameras


def track(path, prop, fn, discrete=False):
    """fn(game second) -> the property's value there. Sets the node's value at the set's first frame too."""
    TRACKS.append((path + ":" + prop, fn, discrete))
    if prop not in ("position", "scale", "radius", "size"):
        SMALL.add(path + ":" + prop)


def shown(path, a, b):
    """The node is seen from second a up to second b."""
    track(path, "visible", lambda f: a <= f < b, discrete=True)


def text_of(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, tuple):
        return vec(v)
    return num(v) if "." in num(v) else num(v) + ".0"      # a shader refuses a whole number where it wants a share


def thinned(samples, near):
    """Drops the looks that a straight line between their neighbours already tells."""
    kept = [samples[0]]
    for i in range(1, len(samples) - 1):
        (a, u), (f, v), (b, w) = kept[-1], samples[i], samples[i + 1]
        t = (f - a) / (b - a)
        guess = lerp(u, w, t)
        off = max(abs(x - y) for x, y in zip(guess, v)) if isinstance(v, tuple) else abs(guess - v)
        # also check the looks already dropped since the last one kept
        dropped = [s for s in samples if a < s[0] < f]
        for g, s in dropped:
            h = lerp(u, w, (g - a) / (b - a))
            off = max(off, max(abs(x - y) for x, y in zip(h, s)) if isinstance(s, tuple) else abs(h - s))
        if off > near:
            kept.append(samples[i])
    kept.append(samples[-1])
    return kept


def looks(a, b):
    n = max(2, round((b - a) / STEP))
    return [a + (b - a) * i / n for i in range(n + 1)]


def animation(state, a, b):
    long = b - a
    out = ['[sub_resource type="Animation" id="Animation_%s"]' % state, "length = %s" % num(long)]
    seen = {path.split(":")[0]: fn for path, fn, _ in TRACKS if path.endswith(":visible")}
    # a thing that is hidden for the whole state needs no tracks but the one that hides it
    wanted = [t for t in TRACKS if t[0].endswith(":visible") or t[0].split("/")[0].split(":")[0] not in seen
              or any(seen[t[0].split("/")[0].split(":")[0]](f) for f in looks(a, b))]
    for i, (path, fn, discrete) in enumerate(wanted):
        frames = looks(a, b)
        if discrete:
            samples = [(a, fn(a))]
            for f in frames[1:-1]:
                if fn(f) != samples[-1][1]:
                    samples.append((f, fn(f)))
        else:
            samples = thinned([(f, fn(min(f, b - 0.0001))) for f in frames], 0.004 if path in SMALL else 0.03)     # its last look is still its own
            if all(s[1] == samples[0][1] for s in samples):
                samples = samples[:1]
        times = ", ".join(num((f - a)) for f, _ in samples)
        out += ['tracks/%d/type = "value"' % i, "tracks/%d/imported = false" % i, "tracks/%d/enabled = true" % i,
                'tracks/%d/path = NodePath("%s")' % (i, path), "tracks/%d/interp = 1" % i, "tracks/%d/loop_wrap = true" % i,
                'tracks/%d/keys = {\n"times": PackedFloat32Array(%s),\n"transitions": PackedFloat32Array(%s),\n"update": %d,\n"values": [%s]\n}'
                % (i, times, ", ".join("1" for _ in samples), 1 if discrete else 0, ", ".join(text_of(v) for _, v in samples))]
    return "\n".join(out) + "\n"



# ---------------------------------------------------------------- what is in it

def within(shot, t):
    a, b = SHOTS[shot]
    return a <= t < b


def in_shots(path, *shots):
    track(path, "visible", lambda t: any(within(s, t) for s in shots), discrete=True)


def scene(name, file, **props):
    line = '[ext_resource type="PackedScene" path="%s%s.tscn" id="%s"]\n' % (METEOR, file, file)
    if line not in FILES:
        FILES.append(line)
    NODES.append("\n".join(['[node name="%s" parent="." instance=ExtResource("%s")]' % (name, file)] + ["%s = %s" % p for p in props.items()]) + "\n")
    return name


def by_shot(t, table, other):
    """table: {shot: fn(t) or a value} -> the value of the shot that runs at t."""
    for shot, value in table.items():
        if within(shot, t):
            return value(t) if callable(value) else value
    return other


def told(path, prop, table, other):
    track(path, prop, lambda t: by_shot(t, table, other))


def ball(name, parent, material, seed):
    """A soft ball of dust: a square that faces the camera, 1 m in radius. -> its path"""
    return node(name, "MeshInstance3D", parent, cast_shadow="0", gi_mode="0", mesh=SQUARE, material_override=mat[material],
                extra_cull_margin="4.0", **{"instance_shader_parameters/seed": num(seed)})


def dust(tag, shot, start, puffs):
    """A bank of dust balls for one shot. puffs: [(paint, seed, place fn(age), size fn(age), thinness fn(age))], age from `start`."""
    root = node(tag, "Node3D", ".")
    a, b = SHOTS[shot]
    shown(root, max(a, start - 0.02), b)
    for i, (paint_, seed, place, size, thin) in enumerate(puffs):
        puff = ball("P%d" % i, root, paint_, seed)
        track(puff, "position", lambda t, fn=place: fn(max(t - start, 0.0)))
        track(puff, "scale", lambda t, fn=size: (max(fn(t - start), 0.01),) * 3)
        track(puff, "transparency", lambda t, fn=thin: clamp(fn(t - start), 0.0, 1.0))


def dust_ring(rng, at, n, near, far, size, seconds, high=0.4, paints=("dust", "pale", "smoke"), thin=((0.0, 0.0), (1.2, 0.05), (2.6, 0.7))):
    """A wall of dust that runs out over the floor from radius `near` to `far` around `at`."""
    out = []
    for i in range(n):
        turn = 2 * math.pi * (i + rng.uniform(-0.3, 0.3)) / n
        reach, k = far * rng.uniform(0.82, 1.12), size * rng.uniform(0.75, 1.3)
        run = lambda s, r=reach: near + (r - near) * out_(s / seconds)
        out.append((paints[i % len(paints)], rng.random(),
                    lambda s, t=turn, w=run, k=k: (at[0] + math.cos(t) * w(s), at[1] + k * (high + 0.25 * clamp(s / seconds)), at[2] + math.sin(t) * w(s)),
                    lambda s, k=k: k * keys(s, [(-0.02, 0.15), (0.12, 0.65), (0.7, 1.05), (2.5, 1.45)]),
                    lambda s: keys(s, list(thin))))
    return out


def crush_y(t):
    """How far the place where the rocks meet has been driven down, in the far shot."""
    return keys(max(t - HIT2, 0.0), [(0.0, 0.0), (0.45, -16.0), (1.6, -34.0)])


def crowns(shot, start, eye, rows):
    """Drawn crowns of dust that stand on the field, turned to the camera at `eye`. rows: [(name, foot, half width from, to, height from, to, late, seed)]"""
    for name, at, w0, w1, h0, h1, late, seed in rows:
        crown = node(name, "MeshInstance3D", ".", cast_shadow="0", gi_mode="0", mesh=CROWN, material_override=mat["crown_dark" if "Back" in name else "crown"],
                     rotation=vec((0.0, math.atan2(eye[0] - at[0], eye[2] - at[2]), 0.0)), **{"instance_shader_parameters/seed": num(seed)})
        shown(crown, max(SHOTS[shot][0], start + late), SHOTS[shot][1])
        track(crown, "position", (lambda t, p=at: add(p, (0.0, crush_y(t), 0.0))) if "Seam" in name else (lambda t, p=at: p))
        track(crown, "scale", lambda t, a=start + late, w0=w0, w1=w1, h0=h0, h1=h1: (lerp(w0, w1, 1 - math.exp(-2.4 * max(t - a, 0.0))), lerp(h0, h1, 1 - math.exp(-1.9 * max(t - a, 0.0))), 1.0))
        track(crown, "instance_shader_parameters/age", lambda t, a=start + late: max(t - a, 0.0))


def camera(shot, place, look, fov, kicks=()):
    """The camera of a shot, a marker named <shot>_to. place, look: fn(t). kicks: [(second, metres, seconds it lasts)]"""
    name = shot + "_to"
    a, b = SHOTS[shot]
    NODES.append('[node name="%s" type="Marker3D" parent="."]\ntransform = %s\ngizmo_extents = 2.0\nmetadata/fov = %s\n' % (name, looking(place(a), look(a)), num(fov)))
    def moved(t):
        t = clamp(t, a, b)
        at = place(t)
        for hit, strength, long in kicks:
            s = t - hit
            if 0 <= s < long:
                k = strength * (1 - s / long) ** 1.5
                at = add(at, (k * math.sin(s * 47 + 1.0), k * 0.9 * math.sin(s * 61 + 1.5), k * 0.5 * math.sin(s * 35 + 2.0)))
        return at
    def turned(t):
        t = clamp(t, a, b)
        way = sub(look(t), place(t))
        return (math.atan2(way[1], math.hypot(way[0], way[2])), math.atan2(-way[0], -way[2]), 0.0)
    track(name, "position", moved)
    track(name, "rotation", turned)


mat = {}
SQUARE = CROWN = ""


def build():
    global SQUARE, CROWN
    SQUARE = resource("QuadMesh", "square", size="Vector2(2, 2)")
    CROWN = resource("QuadMesh", "crown", size="Vector2(2, 1)", center_offset="Vector3(0, 0.5, 0)")
    mat["dust"] = shader("m_dust", "drawn_dust", light_tone="Color(0.66, 0.66, 0.66, 1)", mid_tone="Color(0.52, 0.52, 0.52, 1)", shade_tone="Color(0.42, 0.42, 0.41, 1)")
    mat["pale"] = shader("m_pale", "drawn_dust", light_tone="Color(0.74, 0.74, 0.73, 1)", mid_tone="Color(0.66, 0.66, 0.66, 1)", shade_tone="Color(0.52, 0.52, 0.52, 1)")
    mat["smoke"] = shader("m_smoke", "drawn_dust", light_tone="Color(0.52, 0.52, 0.52, 1)", mid_tone="Color(0.42, 0.42, 0.41, 1)", shade_tone="Color(0.33, 0.33, 0.33, 1)")
    mat["crown"] = shader("m_crown", "drawn_crown")
    mat["crown_dark"] = shader("m_crown_dark", "drawn_crown", light_tone="Color(0.5, 0.5, 0.5, 1)", shade_tone="Color(0.35, 0.35, 0.355, 1)")
    mat["burst"] = shader("m_burst", "seam_burst", priority=60)
    mat["sky"] = shader("m_sky", "sky", priority=-20)
    mat["ring"] = shader("m_ring", "ring", priority=1)
    mat["shadow"] = paint("m_shadow", (1.0, 1.0, 1.0), see=True, verts=False,
                          texture=radial("shadow", [(0.0, (0, 0, 0, 0.72)), (0.72, (0, 0, 0, 0.66)), (1.0, (0, 0, 0, 0.0))]))

    # --- the two rocks ---
    first, second, clouds = scene("First", "meteor_first"), scene("Second", "meteor_second"), scene("Clouds", "meteor_clouds")
    fall, hang = (0.0, 0.25, 0.0), (0.0, -0.08, 0.0)
    share = lambda shot, t: (t - SHOTS[shot][0]) / (SHOTS[shot][1] - SHOTS[shot][0])

    TILT = (-6.0, 0.0, -72.0)           # under it: a ceiling that no picture can hold
    tilt_y = lambda t: lerp(226.0, 186.0, share("tilt", t))
    LAND = (-4.0, 0.0, -44.0)           # from the side: it stands on the ruins and its flank hangs over the enemies
    land_y = lambda t: keys(t, [(SHOTS["land"][0], 90.0), (HIT1, 56.0), (HIT1 + 0.4, 51.0), (SHOTS["land"][1], 49.0)])
    second_y = lambda t: UP + keys(share("second", t), [(0.0, 198.0), (0.3, 170.0), (1.0, 122.0)])
    SEE = {"land": (-58.0, 6.0, 21.0), "crash": (70.0, 9.0, 46.0)}     # where the two far cameras stand
    UP = 200.0                          # the shots in the sky play this high
    REST, BIG = 48.0, 48.0 + 143.0      # the far shot: rock 1 on the field, rock 2 on top of it
    since = lambda t: max(t - HIT2 + 0.15, 0.0)    # the far shot starts with the blow already under way
    crush = lambda t: max(t - LANDS, 0.0)

    seam_low = lambda t: keys(crush(t), [(0.0, 61.0), (0.12, 63.5), (1.0, 69.0)])
    seam_high = lambda t: keys(crush(t), [(0.0, 75.0), (0.12, 72.0), (1.0, 62.0)])

    in_shots(first, "tilt", "land", "second", "gap", "seam", "crash")
    told(first, "position", {
        "tilt": lambda t: (TILT[0], tilt_y(t), TILT[2]), "land": lambda t: (LAND[0], land_y(t), LAND[2]),
        "second": (-30.0, UP - 181.0, 45.0), "gap": (-6.0, UP - 61.0, 0.0),
        "seam": lambda t: (-6.0, UP - seam_low(t), 0.0),
        "crash": lambda t: (LAND[0], keys(since(t), [(0.0, REST), (0.22, REST - 17), (0.6, REST - 30), (1.7, REST - 44)]), LAND[2])}, (0.0, -300.0, 0.0))
    told(first, "radius", {"tilt": 150.0, "second": 90.0}, 60.0)
    told(first, "stream", {"tilt": fall, "land": lambda t: fall if t < HIT1 else keys(t, [(HIT1, fall), (HIT1 + 0.3, hang)])}, hang)
    told(first, "trail", {"second": 0.0, "crash": lambda t: keys(since(t), [(0.0, 1.0), (0.3, 0.0)])}, 1.0)
    told(first, "day", {"second": 0.7, "gap": lambda t: lerp(0.38, 0.22, share("gap", t)), "seam": 0.45, "crash": 0.55}, 1.0)
    told(first, "crack", {"crash": lambda t: keys(since(t), [(0.0, 1.0), (0.2, 1.0)])}, 0.0)
    told(first, "broken", {"crash": lambda t: keys(since(t), [(0.0, 0.02), (0.16, 0.05), (0.4, 0.13), (0.9, 0.22), (1.6, 0.30)])}, 0.0)
    told(first, "haze", {"tilt": 0.1, "land": 0.14, "crash": 0.1}, 0.0)

    in_shots(second, "second", "gap", "seam", "crash")
    told(second, "position", {
        "second": lambda t: (0.0, second_y(t), 0.0),
        "gap": lambda t: (6.0, UP + lerp(83.5, 75.0, share("gap", t)), 0.0),
        "seam": lambda t: (6.0, UP + seam_high(t), 0.0),
        "crash": lambda t: (LAND[0] + 6.0, keys(since(t), [(0.0, BIG), (0.22, BIG - 18), (0.6, BIG - 40), (1.7, BIG - 78)]), LAND[2])}, (0.0, -400.0, 0.0))
    told(second, "radius", {"second": 165.0}, 85.0)
    told(second, "stream", {"second": fall, "gap": fall, "crash": lambda t: keys(since(t), [(0.0, fall), (0.4, hang)])}, fall)
    told(second, "haze", {"second": lambda t: lerp(0.6, 0.38, share("second", t)), "crash": 0.12}, 0.0)
    told(second, "crack", {"crash": lambda t: keys(since(t), [(0.1, 0.0), (0.5, 1.0)])}, 0.0)
    told(second, "broken", {"crash": lambda t: keys(since(t), [(0.3, 0.0), (0.6, 0.16), (1.6, 0.6)])}, 0.0)

    # what bursts off the two: more loose blocks of the same stone, smaller, each bunch thrown its own way
    rng = random.Random(7)
    for i, (turn, away, up, size, late) in enumerate(((98, 62, 42, 26, 0.0), (5, 78, 30, 20, 0.05), (135, 70, 50, 22, 0.02), (22, 88, 58, 13, 0.0),
                                                       (100, 100, 34, 12, 0.08), (-25, 85, 55, 17, 0.1), (165, 90, 44, 18, 0.0), (50, 34, 62, 9, 0.03))):
        a, start = math.radians(turn), HIT2 - 0.05 + late        # turn: 0 = to the right (+X), 90 = towards him (+Z)
        bunch = scene("Fly%d" % i, "meteor_second" if i % 3 == 1 else "meteor_first")
        shown(bunch, max(start, HIT2), SHOTS["crash"][1])
        gone = lambda t, s=start: max(t - s, 0.0)
        track(bunch, "position", lambda t, a=a, w=away, u=up, g=gone: (LAND[0] + math.cos(a) * (44.0 + w * g(t)), 62.0 + u * g(t) - 34.0 * g(t) ** 2, LAND[2] + math.sin(a) * (44.0 + w * g(t))))
        track(bunch, "rotation", lambda t, g=gone, x=rng.uniform(0, 6), v=rng.uniform(-1.6, 1.6): (x + v * g(t), x * 1.7, v * 0.6 * g(t)))
        track(bunch, "radius", lambda t, k=size: k)
        track(bunch, "trail", lambda t: 0.0)
        track(bunch, "day", lambda t: 0.8)
        track(bunch, "broken", lambda t, g=gone: 0.25 + 1.5 * g(t))

    CLOUD = 92.0                        # the deck over the field in the tilt shot
    parted = lambda y, deck, r: math.sqrt(max(0.0, 1 - max(0.0, (y - deck) / r) ** 2)) if (y - deck) < r else 0.0
    in_shots(clouds, "tilt", "second")
    told(clouds, "position", {"tilt": (TILT[0], CLOUD, TILT[2]), "second": (0.0, UP, 0.0)}, (0.0, 900.0, 0.0))
    told(clouds, "radius", {"tilt": 150.0}, 165.0)
    told(clouds, "open", {"tilt": lambda t: 1.3 * parted(tilt_y(t) - 34.0, CLOUD, 150.0), "second": lambda t: 1.35 * parted(second_y(t), UP, 165.0)}, 0.0)
    told(clouds, "gloom", {"tilt": lambda t: lerp(0.15, 0.5, share("tilt", t)), "second": 0.35}, 0.2)

    # --- the sky far behind everything: blue, then the light is taken away ---
    sky = node("Sky", "MeshInstance3D", ".", cast_shadow="0", gi_mode="0", material_override=mat["sky"],
               mesh=resource("SphereMesh", "sky_ball", radius=num(SKY_RADIUS), height=num(SKY_RADIUS * 2), radial_segments="48", rings="24"))
    shown(sky, SHOTS["sign"][0], SHOTS["dust"][1])
    track(sky, "material_override:shader_parameter/meteor_at", lambda t: (0.0, -400.0, -50.0))
    track(sky, "material_override:shader_parameter/meteor_size", lambda t: 40.0)
    track(sky, "material_override:shader_parameter/fade", lambda t: 1.0)
    track(sky, "material_override:shader_parameter/gloom", lambda t: keys(t, [(1.5, 0.0), (2.6, 0.55), (LANDS, 0.6), (SHOTS["dust"][0], 0.35), (SHOTS["dust"][1], 0.2)]))

    # --- the shadow of the first rock runs over the field, towards the camera ---
    shade = node("Shadow", "MeshInstance3D", ".", cast_shadow="0", mesh=resource("PlaneMesh", "shadow_plane", material=mat["shadow"], size="Vector2(2, 2)"))
    in_shots(shade, "tilt", "land")
    told(shade, "position", {"tilt": lambda t: keys(t, [(SHOTS["tilt"][0], (-4.0, 0.07, -92.0)), (SHOTS["tilt"][0] + 1.4, (-2.0, 0.07, -26.0)), (SHOTS["tilt"][1], (-2.0, 0.07, -24.0))], smooth)}, (LAND[0], 0.07, LAND[2]))
    track(shade, "scale", lambda t: (62.0, 1.0, 62.0))

    # --- the dust ---
    rng = random.Random(31)
    foot = (LAND[0], 0.0, LAND[2])
    dust("DustLand", "land", HIT1, dust_ring(rng, foot, 46, 30.0, 45.0, 5.5, 1.1, high=0.2) + dust_ring(rng, foot, 26, 32.0, 38.0, 8.0, 0.9))
    crowns("land", HIT1, SEE["land"], [("CrownLand0", (-27.0, -1.0, -16.0), 34, 70, 6, 30, 0.0, 0.11), ("CrownLand1", (-8.0, -1.0, -6.0), 10, 26, 2, 9, 0.04, 0.43)])

    # the touch in the air: one drawn plate over the whole picture, it reads where the rocks are
    burst = node("SeamBurst", "MeshInstance3D", ".", cast_shadow="0", gi_mode="0", mesh=SQUARE, material_override=mat["burst"], extra_cull_margin="16384.0")
    in_shots(burst, "seam")
    track(burst, "instance_shader_parameters/rock_at", lambda t: (-6.0, UP - seam_low(t), 0.0))
    track(burst, "instance_shader_parameters/upper_at", lambda t: (6.0, UP + seam_high(t), 0.0))
    track(burst, "instance_shader_parameters/age", crush)
    track(burst, "instance_shader_parameters/cracks", lambda t: keys(crush(t), [(0.06, 0.0), (0.35, 0.35), (1.0, 0.85)]))

    # the ground gives way: slabs are pushed up round the rock as it goes down
    for i, (x, z, size, turn) in enumerate(((33.0, 4.0, 17.0, 0.6), (18.0, 18.0, 13.0, 2.3), (42.0, -16.0, 15.0, 4.0))):
        rim = scene("Rim%d" % i, "meteor_first")
        shown(rim, HIT2, SHOTS["crash"][1])
        track(rim, "position", lambda t, x=x, z=z, k=size: (x, k * keys(since(t), [(0.0, -1.5), (0.3, -0.95), (1.5, -0.80)], smooth), z))
        track(rim, "rotation", lambda t, a=turn: (0.0, a, 0.0))
        track(rim, "radius", lambda t, k=size: k)
        track(rim, "trail", lambda t: 0.0)
        track(rim, "broken", lambda t: keys(since(t), [(0.0, 0.05), (0.4, 0.14), (1.6, 0.18)]))

    # the blow: the dust goes up behind the rocks, then in front of them, and runs out over the field
    touch = (LAND[0] + 2, REST + 50.0, LAND[2])
    crowns("crash", HIT2 - 0.1, SEE["crash"], [("CrownBack", (-40.0, -3.0, -90.0), 90, 210, 40, 150, 0.0, 0.05), ("CrownSeam", (23.0, 84.0, -12.0), 34, 92, 16, 66, 0.0, 0.47),
                                               ("CrownSeamLow", (23.5, 85.0, -11.5), 32, 84, -5, -26, 0.03, 0.83), ("CrownMid", (38.0, -3.0, 6.0), 36, 88, 8, 46, 0.05, 0.31),
                                               ("CrownFront", (49.0, -2.0, 19.0), 16, 60, 2, 22, 0.15, 0.72)])
    dust("DustCrash", "crash", HIT2 - 0.1, dust_ring(rng, foot, 30, 46.0, 78.0, 6.5, 1.4, high=0.2) + dust_ring(rng, foot, 16, 42.0, 60.0, 9.0, 1.2, high=0.2)
         + dust_ring(rng, touch, 18, 44.0, 110.0, 13.0, 1.2, high=0.0))
    # behind him: walls of the same dust, already high when the picture opens and still rising
    him = (0.0, 1.0, -4.0)
    crowns("dust", SHOTS["dust"][0] - 0.55, him, [("WallBackLeft", (-30.0, -2.0, 60.0), 26, 40, 26, 58, 0.0, 0.15), ("WallBackRight", (26.0, -2.0, 58.0), 24, 38, 22, 52, 0.05, 0.62),
                                                  ("WallLeft", (-25.0, -2.0, 44.0), 13, 24, 12, 29, 0.1, 0.41), ("WallMid", (0.0, -2.0, 47.0), 13, 23, 9, 24, 0.12, 0.33),
                                                  ("WallRight", (23.0, -2.0, 42.0), 13, 23, 10, 25, 0.15, 0.88)])
    crowns("face", SHOTS["face"][0] - 0.9, him, [("VeilBackLeft", (-15.0, -1.0, 40.0), 12, 20, 9, 19, 0.0, 0.55), ("VeilBackRight", (13.0, -1.0, 38.0), 11, 18, 8, 16, 0.05, 0.19),
                                                 ("VeilLeft", (-12.0, -1.0, 28.0), 5, 9, 3.5, 9, 0.1, 0.09), ("VeilRight", (12.0, -1.0, 27.0), 5, 9, 3, 7.5, 0.2, 0.77)])

    for tag, shot, hit, at, a, b in (("RingCrash", "crash", HIT2, touch, 40.0, 150.0),):
        ring = node(tag, "MeshInstance3D", ".", cast_shadow="0", mesh=resource("PlaneMesh", "mesh_" + tag, material=mat["ring"], size="Vector2(2, 2)"))
        shown(ring, hit - 0.01, hit + 0.42)
        track(ring, "position", lambda t, p=at: p)
        track(ring, "scale", lambda t, h=hit, a=a, b=b: (keys(t - h, [(0, a), (0.8, b)], out_), 1.0, keys(t - h, [(0, a), (0.8, b)], out_)))
        track(ring, "transparency", lambda t, h=hit: keys(t - h, [(0, 0.0), (0.25, 0.3), (0.6, 1.0)]))

    # --- the last gap closed: a white crack on black, right in front of the camera of that shot ---
    FILES.append('[ext_resource type="Shader" path="res://assets/effects/madara/meteor/crack_plate.gdshader" id="crack_plate"]\n')
    FILES.append('[ext_resource type="Texture2D" path="res://assets/props/madara/meteor_cracks.jpg" id="crack_stone"]\n')
    plate = resource("ShaderMaterial", "m_crack", shader='ExtResource("crack_plate")', render_priority="100", **{"shader_parameter/stone": 'ExtResource("crack_stone")'})
    crack = node("Crack", "MeshInstance3D", ".", cast_shadow="0", material_override=plate, position=vec((0.0, UP - 4.0, 77.0)),
                 mesh=resource("QuadMesh", "crack_quad", size="Vector2(3.2, 1.8)"))
    in_shots(crack, "crack")
    track(crack, "instance_shader_parameters/grown", lambda t: keys(t, [(SHOTS["crack"][0], 0.35), (LANDS - 0.08, 1.0)]))

    # --- the cameras ---
    camera("tilt", lambda t: (3.4, 0.55, 9.2), lambda t: add((3.4, 0.55, 9.2), aim(-8.0 + 5.0 * share("tilt", t), keys(share("tilt", t), [(0.0, 5.0), (0.15, 6.5), (0.92, 54.0), (1.0, 56.0)], None))), 60)
    camera("land", lambda t: SEE["land"], lambda t: (0.0, 25.0, -33.0), 60, [(HIT1, 2.8, 1.5)])
    camera("second", lambda t: (0.0, UP - 150.0, 180.0), lambda t: add((0.0, UP - 150.0, 180.0), aim(keys(share("second", t), [(0, -5.0), (1, 0.0)], smooth), keys(share("second", t), [(0.0, 4.0), (0.72, 33.0), (1.0, 35.0)], smooth))), 46)
    camera("gap", lambda t: (0.0, UP - 4.0, 78.0), lambda t: (0.0, UP - 0.5, 0.0), 30)
    camera("crack", lambda t: (0.0, UP - 4.0, 78.0), lambda t: (0.0, UP - 4.0, 0.0), 42)
    camera("seam", lambda t: (0.0, UP - 4.0 + 2.0 * share("seam", t), 104.0 + 8.0 * share("seam", t)), lambda t: (0.0, UP - 18.0, 0.0), 48, [(LANDS, 2.6, 1.0)])
    camera("crash", lambda t: add(SEE["crash"], mul((0.8, 0.05, 0.6), 7.0 * share("crash", t))), lambda t: (-2.0, 40.0, -42.0), 62, [(HIT2, 5.0, 1.6)])


def aim(yaw, pitch):
    """A way to look: yaw 0 = away from Madara (-Z), positive = to the right; pitch = up. Degrees."""
    a, b = math.radians(yaw), math.radians(pitch)
    return (math.sin(a) * math.cos(b) * 10, math.sin(b) * 10, -math.cos(a) * math.cos(b) * 10)


def write():
    build()
    states = [(name, a, b) for name, (a, b) in SHOTS.items()]
    anims = [animation(*s) for s in states]
    library = resource("AnimationLibrary", "library", _data="{\n%s\n}" % ",\n".join('&"%s": SubResource("Animation_%s")' % (s, s) for s, _, _ in sorted(states)))
    player = '[node name="AnimationPlayer" type="AnimationPlayer" parent="."]\nlibraries/ = %s\n' % library
    head = '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://game/battle/stage_sets/stage_set.gd" id="script"]\n' + "".join(FILES)
    root = '[node name="Tengai" type="Node3D"]\nscript = ExtResource("script")\n'
    last = SUBS.pop()           # the library comes after the clips it names
    text = "\n".join([head] + SUBS + anims + [last, root] + NODES + [player]) + "\n"
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(text)
    print("WROTE %s  %d KB, %d nodes, %d tracks" % (OUT, len(text) // 1024, len(NODES) + 1, len(TRACKS)))


if __name__ == "__main__":
    write()
