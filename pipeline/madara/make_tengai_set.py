"""Writes the set of Madara's ultimate: content/presentation/stage_sets/madara_tengai.tscn

  python3 pipeline/madara/make_tengai_set.py

Everything that is seen (two meteors, clouds, shadow, two explosions, lights, four cameras) is described here as
"where it is at card frame f"; the script cuts that into the set's states, the same frames as the card's
`set tengai` row (pipeline/madara/forms/Madara_Ultimate_TengaiShinsei.form.md). Change a number here and run it
again. The meshes are made by make_meteor.py.

Places are metres: 0,0,0 = the floor in the middle of the enemies, +Z towards Madara (about 11.5 away), +X = the
right of the picture seen from behind him.
"""
import math
import os
import random

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "content", "presentation", "stage_sets", "madara_tengai.tscn")

STATES = [("appear", -304, -240), ("descend", -240, -162), ("first", -162, -102), ("second", -102, -30), ("fall", -30, 0), ("blast", 0, 108)]
HIT_ONE, HIT_TWO = -144, 0
STEP = 3            # frames between two looks at a track; straight stretches are dropped again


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

SUBS, NODES, TRACKS, EDITABLE = [], [], [], []
MESHES = ("rock", "chunk", "flame", "puff")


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


def model(name, parent, mesh, material, transform=None, **props):
    """A Node3D that moves, with one of the glb meshes under it in `material`. -> (path of the node, path of the mesh)"""
    here = node(name, "Node3D", parent, **(dict(transform=transform) if transform else {}))
    inst = here + "/M"
    NODES.append('[node name="M" parent="%s" instance=ExtResource("%s")]\n' % (here, mesh))
    child = dict(rock="Rock", chunk="Chunk", flame="Flame", puff="Puff")[mesh]
    more = "\n".join("%s = %s" % p for p in dict(cast_shadow="0", material_override=material, **props).items())
    NODES.append('[node name="%s" parent="%s" index="0"]\n%s\n' % (child, inst, more))
    EDITABLE.append(inst)
    return here, inst + "/" + child


def track(path, prop, fn, discrete=False):
    """fn(card frame) -> the property's value there. Sets the node's value at the set's first frame too."""
    TRACKS.append((path + ":" + prop, fn, discrete))


def shown(path, a, b):
    """The node is seen from frame a up to frame b."""
    track(path, "visible", lambda f: a <= f < b, discrete=True)


def text_of(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, tuple):
        return vec(v)
    return num(v)


def thinned(samples):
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
        if off > 0.03:
            kept.append(samples[i])
    kept.append(samples[-1])
    return kept


def animation(state, a, b):
    long = (b - a) / 60.0
    out = ['[sub_resource type="Animation" id="Animation_%s"]' % state, "length = %s" % num(long)]
    seen = {path.split(":")[0]: fn for path, fn, _ in TRACKS if path.endswith(":visible")}
    # a thing that is hidden for the whole state needs no tracks but the one that hides it
    wanted = [t for t in TRACKS if t[0].endswith(":visible") or t[0].split("/")[0].split(":")[0] not in seen
              or any(seen[t[0].split("/")[0].split(":")[0]](f) for f in range(a, b + 1))]
    for i, (path, fn, discrete) in enumerate(wanted):
        frames = list(range(a, b, STEP)) + [b]
        if discrete:
            samples = [(a, fn(a))]
            for f in range(a + 1, b):
                if fn(f) != samples[-1][1]:
                    samples.append((f, fn(f)))
        else:
            samples = thinned([(f, fn(f)) for f in frames])
            if all(s[1] == samples[0][1] for s in samples):
                samples = samples[:1]
        times = ", ".join(num((f - a) / 60.0) for f, _ in samples)
        out += ['tracks/%d/type = "value"' % i, "tracks/%d/imported = false" % i, "tracks/%d/enabled = true" % i,
                'tracks/%d/path = NodePath("%s")' % (i, path), "tracks/%d/interp = 1" % i, "tracks/%d/loop_wrap = true" % i,
                'tracks/%d/keys = {\n"times": PackedFloat32Array(%s),\n"transitions": PackedFloat32Array(%s),\n"update": %d,\n"values": [%s]\n}'
                % (i, times, ", ".join("1" for _ in samples), 1 if discrete else 0, ", ".join(text_of(v) for _, v in samples))]
    return "\n".join(out) + "\n"


# ---------------------------------------------------------------- what is in it

def spin(f, rate, start=(0.0, 0.0, 0.0)):
    return tuple(s + r * (f + 300) / 60.0 for s, r in zip(start, rate))


def meteor(name, size, way, a, b, rate, seed, tilt, shown_from=None):
    """way: [(frame, place)]. size: radius in metres. -> fn(frame) place"""
    rng = random.Random(seed)
    place = lambda f: keys(f, way)
    root = node(name, "Node3D", ".")
    shown(root, shown_from if shown_from is not None else a, b)
    track(root, "position", place)
    rock, _ = model("Rock", root, "rock", mat["rock"], basis((size, 0, 0), (0, size, 0), (0, 0, size), (0, 0, 0)))
    track(rock, "rotation", lambda f: spin(f, rate, tilt))
    track(rock, "scale", lambda f: (size, size, size))
    # fire streaming away behind it, up and back along its path
    back = norm(sub(way[0][1], way[-1][1]))
    tail = node("Tail", "Node3D", root, transform=up_along(back))
    for i, (scale, turn) in enumerate(((1.04, 0.0), (0.86, 1.9))):
        flame, _ = model("Flame%d" % i, tail, "flame", mat["flame"], basis((size * scale, 0, 0), (0, size * scale, 0), (0, 0, size * scale), (0, 0, 0)))
        phase = turn + i
        track(flame, "scale", lambda f, s=scale, p=phase: (size * s * (1 + 0.07 * math.sin(f * 0.55 + p)), size * s * (1.0 + 0.2 * math.sin(f * 0.37 + p * 2)), size * s * (1 + 0.07 * math.cos(f * 0.49 + p))))
        track(flame, "rotation", lambda f, p=phase, d=(1 if i == 0 else -1): (0.0, p + d * f * 0.021, 0.0))
    # a glow round it
    halo = node("Halo", "MeshInstance3D", root, cast_shadow="0", mesh=resource("QuadMesh", "halo_%s" % name, material=mat["halo"], size="Vector2(%s, %s)" % (num(size * 3.6), num(size * 3.6))))
    track(halo, "scale", lambda f: (1 + 0.05 * math.sin(f * 0.43),) * 3)
    # pieces that break off and fall behind
    for i in range(7):
        side = norm((rng.uniform(-1, 1), rng.uniform(-0.6, 1), rng.uniform(-1, 1)))
        start, speed, small = rng.uniform(0, 1), rng.uniform(0.35, 0.8), size * rng.uniform(0.035, 0.11)
        bit, _ = model("Bit%d" % i, root, "chunk", mat["rock"])
        life = lambda f, s=start, v=speed: (s + v * (f + 300) / 60.0) % 1.0
        track(bit, "position", lambda f, s=side, l=life: add(mul(s, size * (1.0 + 0.7 * l(f))), mul(back, size * 1.7 * l(f))))
        track(bit, "scale", lambda f, k=small, l=life: (k * math.sin(math.pi * clamp(l(f), 0.02, 0.98)),) * 3)
        track(bit, "rotation", lambda f, k=i: spin(f, (1.7 + k % 3, 1.1, 0.6 + k % 4 * 0.3)))
    return place


def clouds(name, centre, radius, a, b, seed, push):
    """A ring of cloud that the meteor shoves apart."""
    rng = random.Random(seed)
    root = node(name, "Node3D", ".")
    shown(root, a, b)
    for i in range(11):
        turn = 2 * math.pi * i / 11 + rng.uniform(-0.2, 0.2)
        far = radius * rng.uniform(1.25, 1.85)
        high = rng.uniform(-0.18, 0.16) * radius
        wide = radius * rng.uniform(0.26, 0.5)
        cloud, mesh = model("C%d" % i, root, "puff", mat["cloud"], transparency="0.6")
        track(cloud, "position", lambda f, t=turn, r=far, h=high: add(centre, (math.cos(t) * r * (1 + push * out_((f - a) / (b - a))), h, math.sin(t) * r * 0.75 * (1 + push * out_((f - a) / (b - a))))))
        track(cloud, "scale", lambda f, w=wide: (w * (1 + 0.25 * (f - a) / (b - a)), w * 0.3, w * 0.8 * (1 + 0.25 * (f - a) / (b - a))))
        track(mesh, "transparency", lambda f: keys(f, [(a, 1.0), (a + 24, 0.6), (b - 40, 0.68), (b - 2, 1.0)]))


def burst(tag, at, hit, big, gone, seed):
    """An explosion: white heart, rolling fire, smoke that climbs, a ring over the floor, dust and stones."""
    rng = random.Random(seed)
    root = node(tag, "Node3D", ".")
    shown(root, hit - 1, gone)
    age = lambda f: f - hit

    heart, heart_mesh = model("Heart", root, "puff", mat["heart"])
    track(heart, "position", lambda f: add(at, (0, big * 0.28, 0)))
    track(heart, "scale", lambda f: (keys(age(f), [(-1, big * 0.15), (5, big * 0.52), (16, big * 0.62), (48, big * 0.45)], smooth),) * 3)
    track(heart, "rotation", lambda f: spin(f, (0.3, 0.9, 0.2)))
    track(heart_mesh, "transparency", lambda f: keys(age(f), [(0, 0.05), (10, 0.2), (36, 1.0)]))

    # fire: inner balls first, outer ones later and deeper in colour
    for i in range(18):
        turn = 2 * math.pi * i / 18 * 3 + rng.uniform(-0.3, 0.3)
        lift = rng.uniform(0.04, 0.95) ** 1.4
        ring = math.sqrt(1 - lift * lift * 0.75)
        way = (math.cos(turn) * ring * 1.45, lift * 1.05, math.sin(turn) * ring * 0.42)
        far, size = big * rng.uniform(0.5, 1.1), big * rng.uniform(0.24, 0.42)
        late = i % 6
        inner = far < big * 0.66
        ball, mesh = model("F%d" % i, root, "puff", mat["fire"] if inner else mat["deep"])
        track(ball, "position", lambda f, w=way, r=far, l=late: add(at, mul(w, r * out_((age(f) - l) / 34.0) + r * 0.16 * clamp((age(f) - 34) / 70.0)), (0, big * 0.22 * clamp((age(f) - 14) / 80.0), 0)))
        track(ball, "scale", lambda f, s=size, l=late: (s * keys(age(f) - l, [(0, 0.12), (10, 0.9), (30, 1.12), (90, 0.7)]),) * 3)
        track(ball, "rotation", lambda f, k=i: spin(f, (0.5 + k % 3 * 0.2, 0.3, 0.4)))
        track(mesh, "transparency", lambda f, l=late: keys(age(f) - l, [(0, 0.0), (20, 0.05), (40, 1.0)]))

    # smoke that climbs into a head on a stalk
    for i in range(14):
        head = i < 9
        turn = 2 * math.pi * i / (9 if head else 5) + rng.uniform(-0.25, 0.25)
        wide = big * (rng.uniform(0.25, 0.68) if head else rng.uniform(0.05, 0.2))
        high = big * (rng.uniform(1.0, 1.45) if head else rng.uniform(0.15, 0.85))
        size = big * (rng.uniform(0.3, 0.44) if head else rng.uniform(0.2, 0.3))
        late = 6 + i % 6 * 2
        ball, mesh = model("S%d" % i, root, "puff", mat["smoke"] if i % 3 else mat["ember"])
        track(ball, "position", lambda f, t=turn, w=wide, h=high, l=late: add(at, (math.cos(t) * w * out_((age(f) - l) / 60.0), h * out_((age(f) - l) / 70.0) + big * 0.08 * clamp((age(f) - 60) / 60.0), math.sin(t) * w * 0.4 * out_((age(f) - l) / 60.0))))
        track(ball, "scale", lambda f, s=size, l=late: (s * keys(age(f) - l, [(0, 0.05), (20, 0.85), (70, 1.15), (110, 1.2)]),) * 3)
        track(ball, "rotation", lambda f, k=i: spin(f, (0.1, 0.25 if k % 2 else -0.25, 0.08)))
        end = min(gone - hit, 100)
        track(mesh, "transparency", lambda f, l=late, e=end: keys(age(f), [(l, 1.0), (l + 6, 0.12), (max(e - 46, l + 8), 0.3), (e - 2, 1.0)]))

    # shock ring and dust wall over the floor
    ring = node("Ring", "MeshInstance3D", root, cast_shadow="0", mesh=resource("TorusMesh", "ring_%s" % tag, material=mat["ring"], inner_radius="0.86", outer_radius="1.0", rings="48", ring_segments="6"))
    track(ring, "position", lambda f: add(at, (0, 0.25, 0)))
    track(ring, "scale", lambda f: (keys(age(f), [(0, 1.0), (30, big * 2.7)], out_), big * 0.14, keys(age(f), [(0, 1.0), (30, big * 2.7)], out_)))
    track(ring, "transparency", lambda f: keys(age(f), [(0, 0.0), (10, 0.25), (32, 1.0)]))
    for i in range(16):
        turn = 2 * math.pi * i / 16 + rng.uniform(-0.1, 0.1)
        far, size = big * rng.uniform(1.6, 2.2), big * rng.uniform(0.22, 0.36)
        ball, mesh = model("D%d" % i, root, "puff", mat["dust"])
        track(ball, "position", lambda f, t=turn, r=far, s=size: add(at, (math.cos(t) * r * out_(age(f) / 40.0), s * 0.35, math.sin(t) * r * out_(age(f) / 40.0))))
        track(ball, "scale", lambda f, s=size: tuple(keys(age(f), [(0, 0.1), (14, 0.9), (44, 1.25)]) * s * k for k in (1.0, 0.45, 1.0)))
        track(mesh, "transparency", lambda f: keys(age(f), [(0, 0.3), (14, 0.55), (36, 1.0)]))

    # stones
    for i in range(20):
        turn = rng.uniform(0, 2 * math.pi)
        out_speed, up_speed = big * rng.uniform(0.9, 2.3), big * rng.uniform(1.0, 2.8)
        size = big * rng.uniform(0.028, 0.1)
        bit, _ = model("B%d" % i, root, "chunk", mat["rock"])
        def place(f, t=turn, o=out_speed, u=up_speed):
            s = max(age(f), 0) / 60.0
            return add(at, (math.cos(t) * o * s, max(u * s - 0.5 * big * 3.4 * s * s, 0.1), math.sin(t) * o * 0.7 * s))
        track(bit, "position", place)
        track(bit, "scale", lambda f, k=size: (k * keys(age(f), [(0, 0.3), (6, 1.0), (60, 1.0), (84, 0.0)]),) * 3)
        track(bit, "rotation", lambda f, k=i: spin(f, (4 + k % 3, 2 + k % 2, 1)))

    glow = node("Flash", "MeshInstance3D", root, cast_shadow="0", mesh=resource("QuadMesh", "flash_%s" % tag, material=mat["glow"], size="Vector2(%s, %s)" % (num(big * 4.4), num(big * 4.4))))
    track(glow, "position", lambda f: add(at, (0, big * 0.35, 0)))
    track(glow, "scale", lambda f: (keys(age(f), [(-1, 0.3), (6, 1.0), (60, 1.15)], smooth),) * 3)
    track(glow, "transparency", lambda f: keys(age(f), [(-1, 1.0), (6, 0.12), (22, 0.55), (42, 1.0)]))


def lamp(name, at_fn, reach, energy_fn, tint):
    path = node(name, "OmniLight3D", ".", light_color=colour(tint), light_energy="0", light_specular="0", omni_range=num(reach), omni_attenuation="1.2")
    track(path, "position", at_fn)
    track(path, "light_energy", energy_fn)


def marker(name, at, to, fov):
    NODES.append('[node name="%s" type="Marker3D" parent="."]\ntransform = %s\ngizmo_extents = 2.0\nmetadata/fov = %s\n' % (name, looking(at, to), num(fov)))


def shake(name, at, to, hit, strength, long):
    """The camera of a view shakes: the game has no shake of its own before the hit."""
    def moved(f):
        s = f - hit
        if not 0 <= s < long:
            return at
        k = strength * (1 - s / long) ** 1.6
        return add(at, (k * math.sin(s * 2.3), k * 0.8 * math.sin(s * 3.1 + 1.0), k * 0.5 * math.sin(s * 1.7 + 2.0)))
    track(name, "position", moved)


mat = {}


def build():
    mat["rock"] = paint("m_rock", (1.25, 1.12, 1.08))
    mat["flame"] = paint("m_flame", (1.35, 0.9, 0.6, 0.62), add_=True)
    mat["halo"] = paint("m_halo", (1.0, 1.0, 1.0), add_=True, verts=False, billboard=True, priority=-1,
                        texture=radial("halo", [(0.0, (1.6, 0.55, 0.1, 0.5)), (0.5, (1.2, 0.33, 0.05, 0.34)), (0.72, (0.8, 0.16, 0.03, 0.14)), (1.0, (0.6, 0.08, 0.02, 0.0))]))
    mat["glow"] = paint("m_glow", (1.0, 1.0, 1.0), add_=True, verts=False, billboard=True,
                        texture=radial("glow", [(0.0, (2.4, 1.7, 0.8, 0.85)), (0.3, (1.8, 0.7, 0.14, 0.6)), (0.65, (1.0, 0.22, 0.04, 0.2)), (1.0, (0.6, 0.08, 0.02, 0.0))]))
    mat["ring"] = paint("m_ring", (2.4, 1.2, 0.45, 0.75), add_=True, verts=False)
    mat["heart"] = paint("m_heart", (2.9, 1.8, 0.55))
    mat["fire"] = paint("m_fire", (1.9, 0.62, 0.1))
    mat["deep"] = paint("m_deep", (1.25, 0.25, 0.05))
    mat["ember"] = paint("m_ember", (0.85, 0.2, 0.09))
    mat["smoke"] = paint("m_smoke", (0.34, 0.17, 0.14))
    mat["dust"] = paint("m_dust", (0.52, 0.32, 0.22))
    mat["cloud"] = paint("m_cloud", (0.36, 0.2, 0.2))
    mat["shadow"] = paint("m_shadow", (1.0, 1.0, 1.0), see=True, verts=False,
                          texture=radial("shadow", [(0.0, (0, 0, 0, 0.85)), (0.55, (0, 0, 0, 0.7)), (1.0, (0, 0, 0, 0.0))]))

    one = meteor("MeteorOne", 17.0, [(-300, (-9.0, 58.0, -38.0)), (-240, (-6.0, 45.0, -28.0)), (-162, (-5.0, 33.0, -20.0)), (-150, (-4.0, 21.0, -14.0)), (HIT_ONE, (-3.0, 8.0, -9.0))],
                 -304, HIT_ONE + 3, (0.09, 0.16, 0.05), 3, (0.3, 0.5, -0.2))
    two = meteor("MeteorTwo", 22.0, [(-102, (3.0, 84.0, -52.0)), (-66, (2.0, 70.0, -40.0)), (-30, (1.0, 56.0, -32.0)), (-14, (0.5, 38.0, -23.0)), (HIT_TWO, (0.0, 11.0, -13.0))],
                 -102, HIT_TWO + 2, (-0.07, 0.11, -0.04), 8, (2.2, 1.1, 0.7))

    clouds("CloudsOne", (-6.0, 56.0, -34.0), 18.0, -304, -150, 21, 0.45)
    clouds("CloudsTwo", (1.0, 70.0, -44.0), 22.0, -102, 0, 22, 0.5)

    # the shadow that swallows them before the second one arrives
    shade = node("Shadow", "MeshInstance3D", ".", cast_shadow="0", mesh=resource("PlaneMesh", "shadow_plane", material=mat["shadow"], size="Vector2(2, 2)"))
    shown(shade, -84, 1)
    track(shade, "position", lambda f: keys(f, [(-84, (6.0, 0.06, -8.0)), (-30, (3.0, 0.06, -3.0)), (0, (0.0, 0.06, -2.0))]))
    track(shade, "scale", lambda f: (keys(f, [(-84, 4.0), (-30, 11.0), (0, 16.0)]), 1.0, keys(f, [(-84, 4.0), (-30, 11.0), (0, 14.0)])))
    track(shade, "transparency", lambda f: keys(f, [(-84, 1.0), (-60, 0.25), (-8, 0.0), (0, 0.0)]))

    burst("BlastOne", (-1.0, 0.0, -7.0), HIT_ONE, 12.0, -40, 31)
    burst("BlastTwo", (0.0, 0.0, -14.0), HIT_TWO, 23.0, 109, 47)

    # the light the meteors and the fire throw on the arena and the bodies
    lamp("MeteorLamp", lambda f: add(mul(add(one(f) if f < HIT_ONE else two(f), (0, 0, 10.0)), 0.55), (0, 2.0, 0)), 60.0,
         lambda f: keys(f, [(-300, 0.0), (-240, 1.6), (-150, 3.4), (HIT_ONE, 0.0), (-103, 0.0), (-72, 1.2), (-30, 2.4), (-2, 4.0), (0, 0.0)]), (1.0, 0.45, 0.15))
    lamp("FireLamp", lambda f: (0.0, 5.0, -3.0 if f < HIT_TWO - 2 else -5.0), 30.0,
         lambda f: keys(f, [(-146, 0.0), (-139, 4.5), (-120, 2.4), (-80, 0.7), (-60, 0.0), (-2, 0.0), (6, 7.0), (30, 4.0), (70, 2.0), (108, 0.8)]), (1.0, 0.5, 0.18))

    # the cameras of the S rows SET:sky, SET:first, SET:second and SET:blast
    marker("sky_from", (1.9, 1.25, 14.6), (-0.4, 2.7, 10.6), 55)
    marker("sky_to", (8.0, 1.6, 22.5), (-3.0, 19.0, -13.0), 66)
    marker("first_from", (27.0, 9.0, 31.0), (-1.0, 12.0, -6.0), 68)
    marker("first_to", (27.0, 9.0, 31.0), (-1.0, 12.0, -6.0), 68)
    marker("second_from", (10.0, 2.0, 27.0), (-1.0, 9.0, -10.0), 74)
    marker("second_to", (10.0, 2.0, 27.0), (0.0, 33.0, -16.0), 74)
    marker("blast_from", (17.0, 4.5, 28.0), (-1.0, 13.0, -10.0), 74)
    marker("blast_to", (34.0, 19.0, 50.0), (-1.0, 9.0, -9.0), 68)
    shake("first_to", (27.0, 9.0, 31.0), None, HIT_ONE, 1.1, 30)


def write():
    build()
    glbs = "".join('[ext_resource type="PackedScene" path="res://assets/props/madara/meteor_%s.glb" id="%s"]\n' % (m, m) for m in MESHES)
    anims = [animation(*s) for s in STATES]
    library = resource("AnimationLibrary", "library", _data="{\n%s\n}" % ",\n".join('&"%s": SubResource("Animation_%s")' % (s, s) for s, _, _ in sorted(STATES)))
    player = '[node name="AnimationPlayer" type="AnimationPlayer" parent="."]\nlibraries/ = %s\n' % library
    head = ('[gd_scene format=3]\n\n[ext_resource type="Script" path="res://game/battle/stage_sets/stage_set.gd" id="script"]\n' + glbs)
    root = '[node name="Tengai" type="Node3D"]\nscript = ExtResource("script")\n'
    last = SUBS.pop()           # the library comes after the clips it names
    text = "\n".join([head] + SUBS + anims + [last, root] + NODES + [player] + ['[editable path="%s"]' % p for p in EDITABLE]) + "\n"
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(text)
    print("WROTE %s  %d KB, %d nodes, %d tracks, states %s" % (OUT, len(text) // 1024, len(NODES) + 1, len(TRACKS), " ".join(s for s, _, _ in STATES)))


write()
