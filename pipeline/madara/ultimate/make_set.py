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

HIT1, HIT2 = 6.80, 13.85  # the first rock lands; the second drives it into them
LANDS = 12.65        # the two rocks touch
SHOTS = {"sign": (1.10, 2.70), "tilt": (2.70, 6.10), "land": (6.10, 8.00), "face": (8.00, 9.90), "second": (9.90, 11.80),
         "gap": (11.80, 12.40), "crack": (12.40, LANDS), "seam": (LANDS, HIT2), "crash": (HIT2, 15.55), "dust": (15.55, 16.85)}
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
    """A material with one of meteor_<name>.gdshader. params: the uniforms that differ from the shader's own."""
    code = "shader_" + name
    line = '[ext_resource type="Shader" path="%smeteor_%s.gdshader" id="%s"]\n' % (MADARA, name, code)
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
    return num(v)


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
    FILES.append('[ext_resource type="PackedScene" path="res://assets/effects/madara/meteor/%s.tscn" id="%s"]\n' % (file, file))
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


def crown(rng, at, n, wide, high, size, seconds, paints=("dust", "pale", "smoke")):
    """Dust thrown outward and up from a touch in the air: jagged, in tongues, it hangs and rolls."""
    out = []
    for i in range(n):
        turn = 2 * math.pi * i / n * 3 + rng.uniform(-0.2, 0.2)
        w, h = wide * rng.uniform(0.45, 1.1), high * rng.choice((-0.35, -0.1, 0.3, 0.65, 1.0)) * rng.uniform(0.7, 1.1)
        k, late = size * rng.uniform(0.6, 1.25), rng.uniform(0.0, 0.1)
        out.append((paints[i % len(paints)], rng.random(),
                    lambda s, t=turn, w=w, h=h, l=late: (at[0] + math.cos(t) * (wide * 0.25 + w * out_((s - l) / seconds)), at[1] + h * out_((s - l) / seconds), at[2] + math.sin(t) * (wide * 0.25 + w * out_((s - l) / seconds))),
                    lambda s, k=k, l=late: k * keys(s - l, [(-0.02, 0.1), (0.1, 0.6), (0.6, 1.0), (2.5, 1.4)]),
                    lambda s: keys(s, [(0.0, 0.0), (1.4, 0.0), (2.6, 0.35)])))
    return out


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
SQUARE = ""


def build():
    global SQUARE
    SQUARE = resource("QuadMesh", "square", size="Vector2(2, 2)")
    mat["dust"] = shader("m_dust", "dust", light_tone="Color(0.6, 0.585, 0.56, 1)", shade_tone="Color(0.33, 0.325, 0.33, 1)", soft="0.3")
    mat["pale"] = shader("m_pale", "dust", light_tone="Color(0.76, 0.745, 0.71, 1)", shade_tone="Color(0.45, 0.445, 0.45, 1)", soft="0.3")
    mat["smoke"] = shader("m_smoke", "dust", light_tone="Color(0.42, 0.41, 0.4, 1)", shade_tone="Color(0.21, 0.21, 0.225, 1)", soft="0.3")
    mat["sky"] = shader("m_sky", "sky", priority=-20)
    mat["ring"] = shader("m_ring", "ring", priority=1)
    mat["shadow"] = paint("m_shadow", (1.0, 1.0, 1.0), see=True, verts=False,
                          texture=radial("shadow", [(0.0, (0, 0, 0, 0.72)), (0.72, (0, 0, 0, 0.66)), (1.0, (0, 0, 0, 0.0))]))

    # --- the two rocks ---
    first, second, clouds = scene("First", "meteor_first"), scene("Second", "meteor_second"), scene("Clouds", "meteor_clouds")
    fall, hang = (0.0, 0.25, 0.0), (0.0, -0.08, 0.0)
    share = lambda shot, t: (t - SHOTS[shot][0]) / (SHOTS[shot][1] - SHOTS[shot][0])

    TILT = (-6.0, 0.0, -72.0)           # under it: a ceiling that no picture can hold
    tilt_y = lambda t: lerp(232.0, 170.0, share("tilt", t))
    LAND = (-4.0, 0.0, -47.0)           # from the side: it stands on the ruins and its flank hangs over the enemies
    land_y = lambda t: keys(t, [(SHOTS["land"][0], 90.0), (HIT1, 56.0), (HIT1 + 0.5, 51.0), (SHOTS["land"][1], 49.0)])
    second_y = lambda t: UP + keys(share("second", t), [(0.0, 158.0), (0.3, 130.0), (1.0, 97.0)])
    UP = 200.0                          # the shots in the sky play this high
    REST, BIG = 48.0, 48.0 + 143.0      # the far shot: rock 1 on the field, rock 2 on top of it
    since = lambda t: max(t - HIT2 + 0.15, 0.0)    # the far shot starts with the blow already under way
    crush = lambda t: max(t - LANDS, 0.0)

    in_shots(first, "tilt", "land", "second", "gap", "seam", "crash")
    told(first, "position", {
        "tilt": lambda t: (TILT[0], tilt_y(t), TILT[2]), "land": lambda t: (LAND[0], land_y(t), LAND[2]),
        "second": (-19.0, UP - 150.0, 45.0), "gap": (-6.0, UP - 61.0, 0.0),
        "seam": lambda t: (-6.0, UP - keys(crush(t), [(0.0, 61.0), (0.12, 63.5), (1.2, 69.0)]), 0.0),
        "crash": lambda t: (LAND[0], keys(since(t), [(0.0, REST), (0.25, REST - 14), (2.2, REST - 34)]), LAND[2])}, (0.0, -300.0, 0.0))
    told(first, "radius", {"tilt": 150.0}, 60.0)
    told(first, "stream", {"tilt": fall, "land": lambda t: fall if t < HIT1 else keys(t, [(HIT1, fall), (HIT1 + 0.3, hang)])}, hang)
    told(first, "trail", {"second": 0.0, "crash": lambda t: keys(since(t), [(0.0, 1.0), (0.3, 0.0)])}, 1.0)
    told(first, "day", {"second": 0.7, "gap": lambda t: lerp(0.6, 0.25, share("gap", t)), "seam": 0.45, "crash": 0.55}, 1.0)
    told(first, "crack", {"seam": lambda t: keys(crush(t), [(0.0, 0.0), (0.15, 0.25), (1.2, 1.0)]), "crash": lambda t: keys(since(t), [(0.0, 1.0), (0.2, 1.0)])}, 0.0)
    told(first, "broken", {"seam": lambda t: keys(crush(t), [(0.4, 0.0), (1.2, 0.03)]), "crash": lambda t: keys(since(t), [(0.0, 0.0), (0.1, 0.03), (0.6, 0.32), (2.2, 0.85)])}, 0.0)
    told(first, "haze", {"tilt": 0.1, "land": 0.14, "crash": 0.1}, 0.0)

    in_shots(second, "second", "gap", "seam", "crash")
    told(second, "position", {
        "second": lambda t: (0.0, second_y(t), 0.0),
        "gap": lambda t: (6.0, UP + lerp(104.0, 75.0, share("gap", t)), 0.0),
        "seam": lambda t: (6.0, UP + keys(crush(t), [(0.0, 75.0), (0.12, 72.0), (1.2, 62.0)]), 0.0),
        "crash": lambda t: (LAND[0] + 6.0, keys(since(t), [(0.0, BIG), (0.25, BIG - 15), (2.2, BIG - 58)]), LAND[2])}, (0.0, -400.0, 0.0))
    told(second, "radius", {"second": 125.0}, 85.0)
    told(second, "stream", {"second": fall, "gap": fall, "crash": lambda t: keys(since(t), [(0.0, fall), (0.4, hang)])}, fall)
    told(second, "haze", {"second": lambda t: lerp(0.6, 0.38, share("second", t)), "crash": 0.12}, 0.0)
    told(second, "crack", {"crash": lambda t: keys(since(t), [(0.1, 0.0), (0.7, 1.0)])}, 0.0)
    told(second, "broken", {"crash": lambda t: keys(since(t), [(0.35, 0.0), (0.9, 0.18), (2.2, 0.55)])}, 0.0)

    CLOUD = 92.0                        # the deck over the field in the tilt shot
    parted = lambda y, deck, r: math.sqrt(max(0.0, 1 - max(0.0, (y - deck) / r) ** 2)) if (y - deck) < r else 0.0
    in_shots(clouds, "tilt", "second")
    told(clouds, "position", {"tilt": (TILT[0], CLOUD, TILT[2]), "second": (0.0, UP, 0.0)}, (0.0, 900.0, 0.0))
    told(clouds, "radius", {"tilt": 150.0}, 125.0)
    told(clouds, "open", {"tilt": lambda t: parted(tilt_y(t), CLOUD, 150.0), "second": lambda t: 1.35 * parted(second_y(t), UP, 125.0)}, 0.0)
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
    told(shade, "position", {"tilt": lambda t: keys(t, [(2.70, (-4.0, 0.07, -92.0)), (4.10, (-2.0, 0.07, -26.0)), (SHOTS["tilt"][1], (-2.0, 0.07, -24.0))], smooth)}, (LAND[0], 0.07, LAND[2]))
    track(shade, "scale", lambda t: (62.0, 1.0, 62.0))

    # --- the dust ---
    rng = random.Random(31)
    foot = (LAND[0], 0.0, LAND[2])
    dust("DustLand", "land", HIT1, dust_ring(rng, foot, 64, 28.0, 43.0, 4.6, 1.3, high=0.2) + dust_ring(rng, foot, 40, 30.0, 36.0, 6.5, 1.0)
         + [(("dust", "pale")[i % 2], rng.random(),
             # sand that keeps running off the hanging flank
             lambda s, x=rng.uniform(-24, 26), z=rng.uniform(-12, 3), d=rng.uniform(0, 1): (x, 13.0 * (1 - ((s * 0.8 + d) % 1.0)) + 0.5, z),
             lambda s, k=rng.uniform(0.7, 1.5): k * clamp(s / 0.3), lambda s: 0.45) for i in range(16)])
    touch = (LAND[0] + 2, REST + 60.0, LAND[2])
    burst = []
    for i in range(70):                 # the ragged crown that runs out of the closed gap
        way, high, k = rng.uniform(-0.15, math.pi + 0.15), rng.uniform(0.0, 1.0), rng.uniform(3.0, 6.5)
        late, far = rng.uniform(0.0, 0.25), rng.uniform(20.0, 46.0)
        out = lambda s, l=late: 1 - math.exp(-3.0 * max(s - l, 0.0))
        burst.append((("dust", "pale", "pale")[i % 3], rng.random(),
                      lambda s, w=way, h=high, f=far, o=out: (math.cos(w) * (6 + f * o(s)), UP - 1.0 - 5.0 * math.sin(w) * o(s) + h * 24.0 * o(s), 4 + math.sin(w) * (6 + 0.75 * f * o(s))),
                      lambda s, k=k, o=out: k * (0.25 + 1.25 * o(s)) * (1 + 0.15 * s), lambda s: 0.0))
    dust("DustSeam", "seam", LANDS, burst)
    dust("DustCrash", "crash", HIT2 - 0.15, crown(rng, touch, 34, 120.0, 70.0, 30.0, 1.2)
         + dust_ring(rng, touch, 34, 34.0, 150.0, 34.0, 1.5, high=0.0, thin=((0.0, 0.0), (0.7, 0.1), (1.7, 0.75)))
         + dust_ring(rng, foot, 40, 45.0, 190.0, 24.0, 1.7) + dust_ring(rng, foot, 26, 30.0, 105.0, 26.0, 1.5))
    bank = []
    for i in range(44):
        x, z = rng.uniform(-62, 62), rng.uniform(24, 60)
        k = rng.uniform(7, 14) * (0.6 + z / 60.0)
        y = k * 0.35 + rng.uniform(0, 0.9) * (z - 14) * 0.75
        bank.append((("dust", "pale", "smoke")[i % 3], rng.random(), lambda s, p=(x, y, z), v=rng.uniform(1.0, 3.0): add(p, (-v * s * 1.6, v * 0.35 * s, -v * s)),
                     lambda s, k=k: k * (1 + 0.12 * s), lambda s: 0.0))
    dust("DustWall", "dust", SHOTS["dust"][0], bank)
    veil = []
    for i in range(16):
        x, z = rng.uniform(-16, 16), rng.uniform(20, 34)
        veil.append((("dust", "smoke")[i % 2], rng.random(), lambda s, p=(x, rng.uniform(-0.5, 5.0), z), v=rng.uniform(0.5, 1.4): add(p, (v * s, 0.1 * s, 0)),
                     lambda s, k=rng.uniform(2.5, 5.0): k, lambda s: 0.35))
    dust("DustVeil", "face", SHOTS["face"][0], veil)

    for tag, shot, hit, at, a, b in (("RingCrash", "crash", HIT2, touch, 40.0, 230.0),):
        ring = node(tag, "MeshInstance3D", ".", cast_shadow="0", mesh=resource("PlaneMesh", "mesh_" + tag, material=mat["ring"], size="Vector2(2, 2)"))
        shown(ring, hit - 0.01, hit + 0.8)
        track(ring, "position", lambda t, p=at: p)
        track(ring, "scale", lambda t, h=hit, a=a, b=b: (keys(t - h, [(0, a), (0.8, b)], out_), 1.0, keys(t - h, [(0, a), (0.8, b)], out_)))
        track(ring, "transparency", lambda t, h=hit: keys(t - h, [(0, 0.0), (0.4, 0.15), (0.8, 1.0)]))

    # --- the last gap closed: a white crack on black, right in front of the camera of that shot ---
    FILES.append('[ext_resource type="Shader" path="res://assets/effects/madara/meteor/crack_plate.gdshader" id="crack_plate"]\n')
    FILES.append('[ext_resource type="Texture2D" path="res://assets/props/madara/meteor_cracks.jpg" id="crack_stone"]\n')
    plate = resource("ShaderMaterial", "m_crack", shader='ExtResource("crack_plate")', render_priority="100", **{"shader_parameter/stone": 'ExtResource("crack_stone")'})
    crack = node("Crack", "MeshInstance3D", ".", cast_shadow="0", material_override=plate, position=vec((0.0, UP - 4.0, 77.0)),
                 mesh=resource("QuadMesh", "crack_quad", size="Vector2(3.2, 1.8)"))
    in_shots(crack, "crack")
    track(crack, "instance_shader_parameters/grown", lambda t: keys(t, [(SHOTS["crack"][0], 0.35), (LANDS - 0.08, 1.0)]))

    # --- the cameras ---
    camera("tilt", lambda t: (3.4, 0.55, 9.2), lambda t: add((3.4, 0.55, 9.2), aim(-8.0 + 5.0 * share("tilt", t), keys(share("tilt", t), [(0.0, 5.0), (0.12, 6.5), (0.9, 55.0), (1.0, 57.0)], None))), 60)
    camera("land", lambda t: (27.0, 1.7, 5.0), lambda t: (-2.0, 11.5, -14.0), 66, [(HIT1, 1.1, 1.0)])
    camera("second", lambda t: (0.0, UP - 150.0, 180.0), lambda t: add((0.0, UP - 150.0, 180.0), aim(keys(share("second", t), [(0, -5.0), (1, 0.0)], smooth), keys(share("second", t), [(0.0, 4.0), (0.72, 33.0), (1.0, 35.0)], smooth))), 46)
    camera("gap", lambda t: (0.0, UP - 4.0, 78.0), lambda t: (0.0, UP, 0.0), 42)
    camera("crack", lambda t: (0.0, UP - 4.0, 78.0), lambda t: (0.0, UP - 4.0, 0.0), 42)
    camera("seam", lambda t: (0.0, UP - 4.0 + 2.0 * share("seam", t), 78.0 + 5.0 * share("seam", t)), lambda t: (0.0, UP, 0.0), 42, [(LANDS, 2.6, 1.0)])
    camera("crash", lambda t: (lerp(136.0, 148.0, share("crash", t)), 74.0, lerp(112.0, 124.0, share("crash", t))), lambda t: (0.0, 80.0, -46.0), 62, [(HIT2, 5.0, 1.8)])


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
