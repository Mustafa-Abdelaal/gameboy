"""Writes the set of Madara's ultimate: content/presentation/stage_sets/madara_tengai.tscn

  python3 pipeline/madara/make_tengai_set.py

Everything that is seen (two meteors, the sky and its parting cloud, shadow, two explosions, lights, four cameras) is described here as
"where it is at card frame f"; the script cuts that into the set's states, the same frames as the card's
`set tengai` row (pipeline/madara/forms/Madara_Ultimate_TengaiShinsei.form.md). Change a number here and run it
again. The meshes are made by make_meteor.py, the rock, air and
sky are drawn by the shaders in assets/props/madara/.

Places are metres: 0,0,0 = the floor in the middle of the enemies, +Z towards Madara (about 11.5 away), +X = the
right of the picture seen from behind him.
"""
import math
import os
import random

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "content", "presentation", "stage_sets", "madara_tengai.tscn")

STATES = [("appear", -304, -240), ("descend", -240, -162), ("first", -162, -92), ("second", -92, -30), ("fall", -30, 0), ("blast", 0, 108)]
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

FILES, SUBS, NODES, TRACKS, EDITABLE = [], [], [], [], []
MESHES = ("one", "two", "chunk", "shell", "puff")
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


def model(name, parent, mesh, material, transform=None, **props):
    """A Node3D that moves, with one of the glb meshes under it in `material`. -> (path of the node, path of the mesh)"""
    here = node(name, "Node3D", parent, **(dict(transform=transform) if transform else {}))
    inst = here + "/M"
    NODES.append('[node name="M" parent="%s" instance=ExtResource("%s")]\n' % (here, mesh))
    child = mesh.capitalize()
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
            samples = thinned([(f, fn(min(f, b - 0.001))) for f in frames])     # its last look is still its own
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


def meteor(name, mesh, size, place, a, b, rate, tilt, seen=None, material="rock"):
    """place: fn(frame). size: fn(frame), the radius in metres. seen(f): when it shows, from a to b if not given. -> fn(frame) place"""
    root = node(name, "Node3D", ".")
    if seen:
        track(root, "visible", seen, discrete=True)
    else:
        shown(root, a, b)
    track(root, "position", place)
    rock, _ = model("Rock", root, mesh, mat[material])
    track(rock, "rotation", lambda f: spin(f, rate, tilt))
    track(rock, "scale", lambda f: (size(f),) * 3)
    # the torn air does not turn with the rock: it streams from the side that falls first, tipped a little away
    # from the camera so that the point its lines leave from sits low on the rock
    for i, (part, grown) in enumerate((("air", 0.97), ("wisps", 1.0))):
        tip = up_along((0.06, 1.0, 0.42))
        holder = node("Air%d" % i, "Node3D", root, transform=tip)
        ball, _ = model("Shell", holder, "shell", mat[part])
        track(ball, "scale", lambda f, w=grown, p=i: (size(f) * w * (1 + 0.006 * math.sin(f * 0.5 + p)),) * 3)


def sky(centres):
    """The dim sky with the cloud the meteors push apart. centres: fn(frame) -> (place, radius, how far pushed)."""
    ball = node("Sky", "MeshInstance3D", ".", cast_shadow="0", gi_mode="0", material_override=mat["sky"],
                mesh=resource("SphereMesh", "sky_ball", radius=num(SKY_RADIUS), height=num(SKY_RADIUS * 2), radial_segments="48", rings="24"))
    shown(ball, -304, 109)
    track(ball, "material_override:shader_parameter/meteor_at", lambda f: centres(f)[0])
    track(ball, "material_override:shader_parameter/meteor_size", lambda f: centres(f)[1])
    track(ball, "material_override:shader_parameter/open", lambda f: centres(f)[2])
    track(ball, "material_override:shader_parameter/fade", lambda f: keys(f, [(-304, 0.0), (-276, 1.0)]))
    track(ball, "material_override:shader_parameter/gloom", lambda f: keys(f, [(-92, 0.0), (-58, 0.6), (HIT_TWO, 0.6), (4, 0.0), (56, 0.25)]))
    track(ball, "material_override:shader_parameter/burn", lambda f: keys(f, [(-1, 0.0), (1, 1.0), (56, 0.9), (108, 0.75)]))


def ball(name, parent, material, seed):
    """A soft ball of dust, smoke or fire: a square that faces the camera, 1 m in radius. -> its path"""
    return node(name, "MeshInstance3D", parent, cast_shadow="0", gi_mode="0", mesh=SQUARE, material_override=mat[material],
                extra_cull_margin="4.0", **{"instance_shader_parameters/seed": num(seed)})


def burst(tag, at, hit, big, gone, seed, fire, floor=0.0, tones=("dust", "pale", "smoke"), seen_to=None, ring_at=None):
    """Where a meteor lands: a white flash, a flat ring racing out, a wall of dust along the floor, a crown of dust that
    climbs, stones. `fire`: orange-white fire in the middle of it. big: metres. floor: how high the ring runs.
    ring_at: its middle on the floor, if that is not `at`.
    tones: the paints of the dust, of its bright puffs and of its dark ones. With fire the dust thins sooner: the field under it must be seen."""
    rng = random.Random(seed)
    root = node(tag, "Node3D", ".")
    shown(root, hit - 1, seen_to or gone)      # after its last picture the dust would only roll through his close-up
    age = lambda f: f - hit
    end = gone - hit

    # the wall that runs out over the floor
    for i in range(30):
        turn = 2 * math.pi * i / 30 + rng.uniform(-0.09, 0.09)
        far, size = big * rng.uniform(1.75, 2.35) * (0.6 if fire else 1.0), big * rng.uniform(0.34, 0.55)
        puff = ball("D%d" % i, root, tones[0] if i % 3 else tones[1], rng.random())
        track(puff, "position", lambda f, t=turn, r=far, s=size: (at[0] + math.cos(t) * (big * 0.45 + r * out_(age(f) / 80.0)), s * (0.35 + 0.35 * clamp(age(f) / 60.0)), at[2] + math.sin(t) * (big * 0.45 + r * out_(age(f) / 80.0))))
        track(puff, "scale", lambda f, s=size: (s * keys(age(f), [(-1, 0.1), (8, 0.7), (40, 1.15), (110, 1.45)]),) * 3)
        track(puff, "transparency", lambda f, k=i: keys(age(f), [(0, 0.0), (30, 0.0), (60, 0.35), (end, 0.85)] if fire else [(0, 0.0), (44, 0.1), (max(end, 70), 0.75)]))

    # the crown: thrown up and outward, then it hangs and rolls
    for i in range(26):
        turn = 2 * math.pi * i / 26 * 3 + rng.uniform(-0.2, 0.2)
        wide, high = big * rng.uniform(0.55, 1.35), big * rng.uniform(0.35, 1.15)
        size, late = big * rng.uniform(0.34, 0.58), i % 4
        puff = ball("S%d" % i, root, tones[0] if i % 3 else tones[2], rng.random())
        track(puff, "position", lambda f, t=turn, w=wide, h=high, l=late: add(at, (math.cos(t) * w * out_((age(f) - l) / 46.0), h * out_((age(f) - l) / 56.0) + big * 0.12 * clamp((age(f) - 40) / 70.0), math.sin(t) * w * out_((age(f) - l) / 46.0))))
        track(puff, "scale", lambda f, s=size, l=late: (s * keys(age(f) - l, [(-1, 0.06), (8, 0.65), (34, 1.05), (110, 1.35)]),) * 3)
        track(puff, "transparency", lambda f: keys(age(f), [(0, 0.0), (34, 0.0), (60, 0.3), (end, 0.8)] if fire else [(0, 0.0), (50, 0.05), (max(end, 70), 0.6)]))

    # the fire: white-orange, it lifts and goes out inside the dust
    if fire:
        for i in range(28):
            turn = 2 * math.pi * i / 28 * 3 + rng.uniform(-0.3, 0.3)
            lift = rng.uniform(0.0, 1.0)
            wide, high = big * rng.uniform(0.35, 1.15) * (1.1 - lift * 0.6), big * (0.1 + 1.15 * lift)
            size, late = big * rng.uniform(0.42, 0.72), i % 4
            puff = ball("F%d" % i, root, "fire", rng.random())
            track(puff, "position", lambda f, t=turn, w=wide, h=high, l=late: add(at, (math.cos(t) * w * out_((age(f) - l) / 30.0), h * out_((age(f) - l) / 40.0) + big * 0.1 * clamp((age(f) - 30) / 60.0), math.sin(t) * w * out_((age(f) - l) / 30.0) + big * 0.3)))
            track(puff, "scale", lambda f, s=size, l=late: (s * keys(age(f) - l, [(-1, 0.1), (7, 0.85), (26, 1.15), (62, 0.8), (90, 0.45)]),) * 3)
            track(puff, "transparency", lambda f, l=late: keys(age(f) - l, [(0, 0.0), (44, 0.0), (70, 0.4), (90, 1.0)]))

    ring = node("Ring", "MeshInstance3D", root, cast_shadow="0", mesh=resource("PlaneMesh", "ring_%s" % tag, material=mat["ring_hot" if fire else "ring"], size="Vector2(2, 2)"))
    # it hangs in the air, its near edge a little higher: lying on the floor a low camera sees only a line of it
    middle = ring_at or at
    track(ring, "position", lambda f: (middle[0], floor, middle[2]))
    track(ring, "rotation", lambda f: (-0.12, 0.0, 0.0))
    wide_at = lambda f: keys(age(f), [(0, big * 0.35), (34, big * 1.5)] if fire else [(0, big * 1.4), (46, big * 2.9)], lambda t: 1 - (1 - t) ** 1.6)
    track(ring, "scale", lambda f: (wide_at(f), 1.0, wide_at(f)))
    track(ring, "transparency", lambda f: keys(age(f), [(0, 0.0), (18, 0.0), (34, 1.0)] if fire else [(0, 0.0), (26, 0.1), (46, 1.0)]))

    # spikes of the floor that the blow drives up, black against the light; none where the fighters stand
    for i in range(16):
        turn = math.radians(-20 + 110 * (i + 0.5) / 16 + rng.uniform(-3, 3))        # 0 = +X, 90 = towards Madara: the side the camera is on
        far, k, tall = big * rng.uniform(0.5, 0.8), big * rng.uniform(0.025, 0.05), rng.uniform(2.6, 4.4)
        x, z = at[0] + math.cos(turn) * far, at[2] + math.sin(turn) * far
        if abs(x) < 16 and z > -14:
            continue
        lean = norm((math.cos(turn) * rng.uniform(0.2, 0.7), 1.0, math.sin(turn) * rng.uniform(0.2, 0.7)))
        foot = node("G%d" % i, "Node3D", root, transform=up_along(lean, (x, 0.0, z)))
        spike, _ = model("Spike", foot, "chunk", mat["fang" if fire else "dark"])
        track(spike, "scale", lambda f, w=k, h=tall, l=i % 3: (w, w * h * keys(age(f) - l, [(0, 0.05), (7, 1.0), (60, 0.85)], out_), w * 0.8))

    # stones: broken blocks that fly out and stay lying
    for i in range(30):
        turn = rng.uniform(0, 2 * math.pi)
        out_speed, up_speed = big * rng.uniform(0.7, 2.4), big * rng.uniform(1.0, 2.9)
        size = big * rng.choice((0.03, 0.045, 0.06, 0.09, 0.13))
        bit, _ = model("B%d" % i, root, "chunk", mat["rock"])
        def place(f, t=turn, o=out_speed, u=up_speed, k=size):
            s = max(age(f), 0) / 60.0
            down = u / (0.5 * big * 3.4)            # seconds until it is on the floor again
            high = u * s - 0.5 * big * 3.4 * s * s if s < down else 0.0
            return (at[0] + math.cos(t) * o * min(s, down), max(high, k * 0.25), at[2] + math.sin(t) * o * min(s, down))
        track(bit, "position", place)
        track(bit, "scale", lambda f, k=size: (k * keys(age(f), [(0, 0.3), (6, 1.0)]),) * 3)
        track(bit, "rotation", lambda f, k=i, d=up_speed / (0.5 * big * 3.4): spin(hit + min(age(f), d * 60.0), (4 + k % 3, 2 + k % 2, 1)))

    glow = node("Flash", "MeshInstance3D", root, cast_shadow="0", mesh=resource("QuadMesh", "flash_%s" % tag, material=mat["glow" if fire else "white"], size="Vector2(%s, %s)" % (num(big * 6.0), num(big * 6.0))))
    # the white one stands far behind the rock, as seen from the camera: a flat square through the rock would whiten its back half
    track(glow, "position", lambda f: add(at, (0, big * 0.35, big * 0.5) if fire else (-big * 1.2, big * 0.9, -big * 2.7)))
    track(glow, "scale", lambda f: (keys(age(f), [(-1, 0.4), (5, 1.0), (60, 1.15)], smooth) * (1.0 if fire else 1.7),) * 3)
    track(glow, "transparency", lambda f: keys(age(f), [(-1, 0.6), (0, 0.0), (3, 0.1), (8, 0.7), (30, 0.88), (56, 1.0)] if fire else [(-1, 0.6), (1, 0.0), (6, 0.1), (24, 0.7), (40, 1.0)]))


def ruin(at, big, seed):
    """What is left of the arena after the second: pieces of the rocks half in the ground, smoke that climbs slowly and
    sparks in the air. Some lie behind Madara, where the last close-up looks."""
    rng = random.Random(seed)
    root = node("Ruin", "Node3D", ".")
    shown(root, HIT_TWO + 3, 109)
    ash = node("Ash", "MeshInstance3D", root, cast_shadow="0", mesh=resource("PlaneMesh", "ash_plane", material=mat["ash"], size="Vector2(420, 420)"))
    track(ash, "position", lambda f: (at[0], 0.05, at[2]))
    # what the last close-up sees behind him: the middle of its picture runs off to the left, so x counts from that line
    seen = lambda x, z: 0.7 - (z - 9.5) * 0.364 + x
    behind = [(seen(x, z), z, k) for x, z, k in ((-5.6, 33.0, 1.9), (-3.0, 45.0, 3.2), (2.9, 30.0, 1.2), (5.0, 37.0, 2.6), (1.0, 54.0, 3.0), (9.0, 47.0, 3.8), (-8.6, 42.0, 3.4), (3.4, 44.0, 2.0), (-7.3, 60.0, 6.0), (13.5, 58.0, 6.0),
                                                       (0.85, 15.5, 1.1), (1.5, 16.5, 1.2))]      # the last two hide a neat brick wall; +x is left in this picture
    front = []
    for i in range(16):
        turn, far = rng.uniform(0, 2 * math.pi), big * rng.uniform(0.35, 1.5)
        front.append((at[0] + math.cos(turn) * far, min(at[2] + math.sin(turn) * far, 1.0), big * rng.uniform(0.07, 0.24)))
    for i, (x, z, k) in enumerate(front + behind):
        bit, _ = model("R%d" % i, root, "chunk" if i % 3 else "one", mat["scorched"])
        if i >= len(front):
            shown(bit, 56, 109)         # only for the last close-up: the far pictures would look over them
        track(bit, "position", lambda f, p=(x, k * (0.12 if i < len(front) else 0.35), z): p)
        track(bit, "rotation", lambda f, r=(rng.uniform(-0.6, 0.6), rng.uniform(0, 6), rng.uniform(-0.6, 0.6)): r)
        track(bit, "scale", lambda f, s=k, far=i >= len(front): (s * 0.75, s * 1.5, s * 0.6) if far else (s, s * 1.25, s))
    # smoke: a low bank between the pieces, and columns that climb from them; a dull glow at their feet
    puffs = [(rng.uniform(-11, 11), rng.uniform(34, 56), rng.uniform(1.6, 3.0), 0.3) for _ in range(12)]
    puffs += [(-7.0, 57.0, 5.5, 0.9), (-4.0, 58.0, 5.0, 1.5), (13.0, 56.0, 5.0, 0.8)]      # in front of the blue hills far away
    for x, z in ((-6.4, 36.0), (-2.6, 50.0), (3.6, 40.0), (7.2, 50.0)):
        puffs += [(x + 0.5 * j + rng.uniform(-0.4, 0.4), z, 0.9 + 0.55 * j, (0.6 + 1.5 * j) / (0.9 + 0.55 * j)) for j in range(6)]
        coal = node("C%d" % len(puffs), "MeshInstance3D", root, cast_shadow="0", mesh=resource("QuadMesh", "coal", material=mat["coal"], size="Vector2(9, 9)"))
        shown(coal, 56, 109)
        track(coal, "position", lambda f, p=(seen(x, z), 0.5, z + 1.0): p)
        track(coal, "transparency", lambda f, k=len(puffs): 0.25 + 0.15 * math.sin(f * 0.13 + k))
    for i, (x, z, k, up) in enumerate(puffs):
        puff = ball("W%d" % i, root, "haze" if i % 3 == 0 else "reek", rng.random())
        shown(puff, 56, 109)
        track(puff, "position", lambda f, p=(seen(x, z), k * up, z), u=up: add(p, (f * 0.006 * (1 + u), f * 0.01 * (1 + u), 0)))
        track(puff, "scale", lambda f, s=k: (s * (1 + f * 0.002),) * 3)
        track(puff, "transparency", lambda f, u=up: min(0.12 + 0.07 * u, 0.6))
    for i in range(26):
        x, y, z = rng.uniform(-9, 9), rng.uniform(0.2, 5.5), rng.uniform(13, 24)
        bit, _ = model("E%d" % i, root, "chunk", mat["spark"])
        track(bit, "position", lambda f, p=(x, y, z), k=i: add(p, (0.35 * math.sin(f * 0.045 + k), f * 0.012, 0)))
        track(bit, "scale", lambda f, k=rng.uniform(0.012, 0.035), n=i: (k * (0.8 + 0.4 * math.sin(f * 0.21 + n)),) * 3)


def lamp(name, at_fn, reach, energy_fn, tint, fall=1.2):
    path = node(name, "OmniLight3D", ".", light_color=colour(tint), light_energy="0", light_specular="0", omni_range=num(reach), omni_attenuation=num(fall))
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
        return add(at, (k * math.sin(s * 0.8 + 1.0), k * 0.8 * math.sin(s * 1.1 + 1.5), k * 0.5 * math.sin(s * 0.6 + 2.0)))
    track(name, "position", moved)


mat = {}
SQUARE = ""


def build():
    global SQUARE
    SQUARE = resource("QuadMesh", "square", size="Vector2(2, 2)")
    tex = {n: texture("meteor_%s.jpg" % n) for n in ("pits", "pits_nor", "cracks", "cracks_nor")}
    mat["rock"] = shader("m_rock", "rock", pits=tex["pits"], pits_normal=tex["pits_nor"], cracks=tex["cracks"], cracks_normal=tex["cracks_nor"])
    mat["air"] = shader("m_air", "air", priority=2)
    mat["wisps"] = shader("m_wisps", "air", priority=3, scales_on="false", strength="0.35")
    mat["sky"] = shader("m_sky", "sky", priority=-20)
    mat["glow"] = paint("m_glow", (1.0, 1.0, 1.0), add_=True, verts=False, billboard=True,
                        texture=radial("glow", [(0.0, (3.0, 2.6, 2.0, 1.0)), (0.3, (2.2, 1.3, 0.55, 0.7)), (0.65, (1.0, 0.42, 0.12, 0.22)), (1.0, (0.6, 0.2, 0.05, 0.0))]))
    mat["white"] = paint("m_white", (1.0, 1.0, 1.0), add_=True, verts=False, billboard=True,
                         texture=radial("white", [(0.0, (3.0, 3.0, 3.1, 1.0)), (0.35, (1.8, 1.9, 2.1, 0.6)), (0.7, (0.8, 0.88, 1.0, 0.18)), (1.0, (0.5, 0.55, 0.7, 0.0))]))
    mat["ring"] = shader("m_ring", "ring", priority=1)
    mat["ring_hot"] = shader("m_ring_hot", "ring", priority=4, band="0.13", trail="0.2", light_tone="Color(1, 0.95, 0.86, 1)", shade_tone="Color(1, 0.62, 0.3, 1)")
    mat["dust"] = shader("m_dust", "dust", light_tone="Color(0.7, 0.7, 0.71, 1)", shade_tone="Color(0.42, 0.43, 0.47, 1)")
    mat["pale"] = shader("m_pale", "dust", light_tone="Color(0.86, 0.87, 0.9, 1)", shade_tone="Color(0.56, 0.58, 0.63, 1)")
    mat["warm"] = shader("m_warm", "dust", light_tone="Color(0.74, 0.42, 0.21, 1)", shade_tone="Color(0.24, 0.12, 0.08, 1)")
    mat["glare"] = shader("m_glare", "dust", light_tone="Color(1, 0.6, 0.27, 1)", shade_tone="Color(0.45, 0.2, 0.1, 1)")
    mat["smoke"] = shader("m_smoke", "dust", light_tone="Color(0.47, 0.48, 0.51, 1)", shade_tone="Color(0.25, 0.26, 0.3, 1)")
    mat["fire"] = shader("m_fire", "dust", priority=1, light_tone="Color(1, 0.42, 0.08, 1)", shade_tone="Color(0.72, 0.14, 0.02, 1)",
                         hot_tone="Color(1, 0.8, 0.42, 1)", hot="0.45", power="1.9", churn="0.9")
    mat["reek"] = shader("m_reek", "dust", light_tone="Color(0.47, 0.29, 0.19, 1)", shade_tone="Color(0.15, 0.09, 0.08, 1)", churn="0.2")
    mat["haze"] = shader("m_haze", "dust", light_tone="Color(0.7, 0.43, 0.26, 1)", shade_tone="Color(0.32, 0.19, 0.14, 1)", churn="0.2")
    mat["scorched"] = shader("m_scorched", "rock", pits=tex["pits"], pits_normal=tex["pits_nor"], cracks=tex["cracks"], cracks_normal=tex["cracks_nor"],
                             sky_light="Color(1, 0.6, 0.34, 1)", under_light="Color(0.4, 0.2, 0.13, 1)", edge_light="Color(1, 0.55, 0.25, 1)", key_from="Vector3(-0.5, 0.35, -0.8)")
    mat["coal"] = paint("m_coal", (1.0, 1.0, 1.0), add_=True, verts=False, billboard=True,
                        texture=radial("coal", [(0.0, (1.1, 0.42, 0.1, 0.7)), (0.4, (0.8, 0.24, 0.05, 0.3)), (1.0, (0.4, 0.1, 0.02, 0.0))]))
    mat["fang"] = paint("m_fang", (0.022, 0.012, 0.01), verts=False)
    mat["dark"] = paint("m_dark", (0.05, 0.052, 0.06), verts=False)
    mat["spark"] = paint("m_spark", (3.2, 1.3, 0.35), verts=False)
    mat["ash"] = paint("m_ash", (1.0, 1.0, 1.0), see=True, verts=False,
                       texture=radial("ash", [(0.0, (0.06, 0.045, 0.035, 0.95)), (0.5, (0.10, 0.07, 0.05, 0.9)), (0.8, (0.15, 0.10, 0.07, 0.7)), (1.0, (0.2, 0.13, 0.09, 0.0))]))
    mat["shadow"] = paint("m_shadow", (1.0, 1.0, 1.0), see=True, verts=False,
                          texture=radial("shadow", [(0.0, (0, 0, 0, 0.85)), (0.6, (0, 0, 0, 0.75)), (1.0, (0, 0, 0, 0.0))]))

    mat["landed"] = shader("m_landed", "rock", pits=tex["pits"], pits_normal=tex["pits_nor"], cracks=tex["cracks"], cracks_normal=tex["cracks_nor"])

    # Every shot has its own size and way: from under it the rock is a ceiling that no picture can hold, from far away it is
    # as wide as the picture is high, and between two shots it can change (the way games and the anime both cheat).
    CLOSE, WIDE, LAST = -162, -92, -30
    def one_way(f):
        if f < CLOSE:
            return keys(f, [(-304, (-6.0, 203.0, -50.0)), (-270, (-6.0, 177.0, -50.0)), (-210, (-6.0, 139.0, -50.0)), (CLOSE, (-6.0, 133.0, -50.0))])
        return keys(f, [(CLOSE, (-14.0, 118.0, -68.0)), (HIT_ONE, (-14.0, 54.0, -68.0))])
    size_one = lambda f: 110.0 if f < CLOSE else 58.0
    # it goes on into the ground and stays there, a dark hill, until the second lands on it
    def rest(f):
        return keys(f, [(HIT_ONE, (-14.0, 54.0, -68.0)), (HIT_ONE + 12, (-14.0, 34.0, -68.0)), (WIDE, (-14.0, 14.0, -68.0))], out_) if f < WIDE else (-10.0, -4.0, -48.0)
    size_rest = lambda f: 58.0 if f < WIDE else 40.0
    def two_way(f):
        if f < LAST:
            return keys(f, [(WIDE, (6.0, 236.0, -12.0)), (-58, (6.0, 186.0, -10.0)), (LAST, (6.0, 176.0, -9.0))])
        return keys(f, [(LAST, (-2.0, 222.0, -60.0)), (HIT_TWO, (-6.0, 156.0, -60.0))], lambda t: t ** 1.5)
    size_two = lambda f: 140.0 if f < LAST else 125.0

    meteor("MeteorOne", "one", size_one, one_way, -304, HIT_ONE + 1, (0.015, 0.05, 0.008), (0.3, 0.5, -0.2))
    model("MeteorOneLanded", ".", "one", mat["landed"])
    landed = "MeteorOneLanded"
    shown(landed, HIT_ONE + 1, HIT_TWO + 3)
    track(landed, "position", rest)
    track(landed, "scale", lambda f: (size_rest(f),) * 3)
    track(landed, "rotation", lambda f: (0.45, 0.6, -0.2))
    track(landed + "/M/One", "material_override:shader_parameter/day", lambda f: keys(f, [(-84, 1.0), (-66, 0.25), (LAST, 0.25), (-29, 0.7), (-10, 0.35)]))
    meteor("MeteorTwo", "two", size_two, two_way, WIDE, HIT_TWO + 3, (-0.012, 0.035, -0.007), (2.2, 1.1, 0.7))

    # once a rock is down its ring is gone from the sky: it is looked for deep under the floor
    down = (0.0, -400.0, -50.0)
    sky(lambda f: (one_way(f) if f < HIT_ONE else down, size_one(f), keys(f, [(-304, 0.1), (CLOSE, 0.9)], out_)) if f < WIDE
        else (two_way(f) if f < HIT_TWO else down, size_two(f), keys(f, [(WIDE, 0.1), (HIT_TWO, 1.2)], out_)))

    # the shadow of the second one runs over the field before it is seen
    shade = node("Shadow", "MeshInstance3D", ".", cast_shadow="0", mesh=resource("PlaneMesh", "shadow_plane", material=mat["shadow"], size="Vector2(2, 2)"))
    shown(shade, WIDE, HIT_TWO + 1)
    track(shade, "position", lambda f: keys(f, [(WIDE, (-4.0, 0.06, -100.0)), (-66, (0.0, 0.06, -12.0)), (LAST, (0.0, 0.06, -10.0))], smooth))
    track(shade, "scale", lambda f: (70.0, 1.0, 70.0))
    track(shade, "transparency", lambda f: 0.1)

    burst("BlastOne", (-12.0, 0.0, -50.0), HIT_ONE, 44.0, WIDE, 31, fire=False, floor=30.0, ring_at=(-14.0, 0.0, -68.0))
    burst("BlastTwo", (-6.0, 0.0, -44.0), HIT_TWO, 66.0, 109, 47, seen_to=58, fire=True, floor=34.0, tones=("warm", "glare", "reek"))
    ruin((-6.0, 0.0, -44.0), 42.0, 5)

    # the light the meteors and the fire throw on the arena and the bodies
    lamp("ColdLamp", lambda f: (0.0, 6.0, -4.0), 34.0, lambda f: keys(f, [(-146, 0.0), (-143, 5.0), (-120, 0.0)]), (0.85, 0.92, 1.0))
    # from the last cut on it stands low in front of Madara: the fire he looks at, in his face and his eyes
    lamp("FireLamp", lambda f: (0.0, 6.0, -5.0) if f < 56 else (-1.6, 1.2, 7.6), 30.0,
         lambda f: keys(f, [(-2, 0.0), (3, 8.0), (30, 5.0), (55, 3.0), (56, 1.4), (108, 1.2)]) * (1 + 0.12 * math.sin(f * 0.6) * (f > 10)), (1.0, 0.6, 0.2))

    # the same fire on the whole field: its hills and walls are blue otherwise. At the end it lights only what is behind him
    lamp("FieldLamp", lambda f: (10.0, 45.0, 10.0) if f < 56 else (-3.0, 7.0, 15.0), 260.0,
         lambda f: keys(f, [(-1, 0.0), (2, 7.0), (55, 4.5), (56, 1.6), (108, 1.4)]), (1.0, 0.5, 0.16), fall=0.2)

    # the cameras of the S rows SET:sky, SET:first, SET:second and SET:blast
    marker("sky_a", (2.2, 1.2, 15.4), (0.9, 1.9, 5.4), 56)
    marker("sky_b", (2.9, 1.7, 17.2), (1.1, 4.2, 7.2), 60)
    marker("sky_c", (3.6, 2.4, 19.1), (1.4, 5.9, 9.1), 64)
    marker("sky_d", (4.3, 3.2, 21.0), (1.7, 7.4, 11.0), 67)
    marker("first_a", (46.0, 13.0, 60.0), (-8.0, 30.0, -36.0), 54)
    marker("first_b", (48.0, 14.0, 63.0), (-8.0, 30.0, -36.0), 54)
    marker("second_a", (10.0, 2.0, 30.0), (-4.0, 8.0, -20.0), 72)
    marker("second_b", (10.0, 2.0, 30.4), (-3.0, 12.0, -20.0), 73)
    marker("second_c", (10.0, 2.0, 30.8), (-1.0, 36.0, -16.0), 74)
    marker("second_d", (10.0, 2.0, 31.0), (0.0, 44.0, -14.0), 74)
    marker("blast_a", (32.0, 5.0, 46.0), (-6.0, 36.0, -44.0), 74)
    marker("blast_b", (32.6, 5.2, 47.0), (-6.0, 36.0, -44.0), 74)
    marker("blast_c", (62.0, 30.0, 98.0), (-5.0, 20.0, -34.0), 70)
    marker("blast_d", (66.0, 33.0, 104.0), (-5.0, 19.0, -34.0), 70)
    shake("first_a", (46.0, 13.0, 60.0), None, HIT_ONE, 1.6, 40)
    shake("first_b", (48.0, 14.0, 63.0), None, HIT_ONE, 1.6, 40)
    # the camera glides from one of these to the next while the blow still shakes it, so they shake as one
    for name, at in (("blast_a", (32.0, 5.0, 46.0)), ("blast_b", (32.6, 5.2, 47.0)), ("blast_c", (62.0, 30.0, 98.0))):
        shake(name, at, None, HIT_TWO, 2.4, 50)


def write():
    build()
    glbs = "".join('[ext_resource type="PackedScene" path="res://assets/props/madara/meteor_%s.glb" id="%s"]\n' % (m, m) for m in MESHES)
    anims = [animation(*s) for s in STATES]
    library = resource("AnimationLibrary", "library", _data="{\n%s\n}" % ",\n".join('&"%s": SubResource("Animation_%s")' % (s, s) for s, _, _ in sorted(STATES)))
    player = '[node name="AnimationPlayer" type="AnimationPlayer" parent="."]\nlibraries/ = %s\n' % library
    head = ('[gd_scene format=3]\n\n[ext_resource type="Script" path="res://game/battle/stage_sets/stage_set.gd" id="script"]\n' + glbs + "".join(FILES))
    root = '[node name="Tengai" type="Node3D"]\nscript = ExtResource("script")\n'
    last = SUBS.pop()           # the library comes after the clips it names
    text = "\n".join([head] + SUBS + anims + [last, root] + NODES + [player] + ['[editable path="%s"]' % p for p in EDITABLE]) + "\n"
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(text)
    print("WROTE %s  %d KB, %d nodes, %d tracks, states %s" % (OUT, len(text) // 1024, len(NODES) + 1, len(TRACKS), " ".join(s for s, _, _ in STATES)))


write()
