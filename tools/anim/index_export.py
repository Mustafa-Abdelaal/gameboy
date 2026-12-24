"""Search numbers for clips that are NOT in the game yet: the raw Star Rail exports, the shared walk and run set, the free packs and the Mixamo stock clips.
  uv run --offline --no-project --with numpy python3 tools/anim/index_export.py [source ...]     no source = every one in clip_sources.json
Writes tools/anim/index/<file of the source>.json with the same measurements as star_rail_in_game.json (index_clips.describe), and for every clip:
"hands" (gap between the hands), "loop", and for a
walk or run cycle "cycle" {step_s, step, speed} in hip heights. Clips without body motion (Star Rail's Adv_Ani_* files hold only hair and cloth) are left out.
A source says where its files are, so tools/anim/move.sh bring can fetch every clip this lists. Only reads the exports."""
import glob, json, os, re, sys, zlib
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.dirname(os.path.dirname(HERE)); sys.path.insert(0, HERE)
os.environ.setdefault('GAMEBOY_REPO', REPO)
import clip_tags, index_clips as ic                                                          # noqa: E402
from unity_anim_to_glb import read_glb                                                       # noqa: E402
F = 60
KEYS = re.compile(r'time: (\S+)\s+value: \{x: ([^,]+), y: ([^,]+), z: ([^,}]+)(?:, w: ([^}]+))?\}')
CTYPE = {5126: ('<f4', 1), 5120: ('i1', 127), 5121: ('u1', 255), 5122: ('<i2', 32767), 5123: ('<u2', 65535)}
WIDTH = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}


def matrices(q):
    x, y, z, w = (q / np.linalg.norm(q, axis=1)[:, None]).T
    return np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w), 2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w),
                     2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], 1).reshape(-1, 3, 3)


def at(times, keys, want):
    """Values of a curve at the wanted times; a turn (4 numbers) takes the short way round."""
    keys = keys.copy()
    if keys.shape[1] == 4:
        for i in range(1, len(keys)):
            if keys[i] @ keys[i - 1] < 0: keys[i] = -keys[i]
    return np.stack([np.interp(want, times, keys[:, k]) for k in range(keys.shape[1])], 1)


class Rig:
    """The skeleton of a .glb and where its bones are for a set of curves {node: {"rot"|"pos": (times, values)}}."""
    def __init__(s, path, bones):
        s.js, s.bin = read_glb(path); s.nodes = s.js['nodes']; s.parent = {c: i for i, n in enumerate(s.nodes) for c in n.get('children', [])}
        clean = lambda n: re.sub(r'^mixamorig[:_]?', '', n.get('name', ''))
        named = {}
        for i, n in enumerate(s.nodes): named.setdefault(clean(n), i)
        s.bone = {b: named[bones[b]] for b in ic.BONES if bones.get(b) in named}
        s.missing = [b for b in ic.BONES if b not in s.bone]; s.need = set()
        for i in s.bone.values():
            while i is not None: s.need.add(i); i = s.parent.get(i)
        s.hash = {}
        for i in s.need:                                                                     # Unity names a bone by the CRC of its path, from any parent down
            path, j = clean(s.nodes[i]), i
            while True:
                s.hash[str(zlib.crc32(path.encode()))] = i; s.hash.setdefault(path, i); j = s.parent.get(j)
                if j is None: break
                path = clean(s.nodes[j]) + '/' + path
        rest = s.pose({}, 1); s.hip = float(rest['Hips'][0][1]); s.toe = float(min(rest['LeftToes'][0][1], rest['RightToes'][0][1]))

    def pose(s, curves, n):
        want, done = np.arange(n) / F, {}
        def world(i):
            if i in done: return done[i]
            node, c = s.nodes[i], curves.get(i, {})
            R = matrices(at(*c['rot'], want)) if 'rot' in c else np.tile(matrices(np.array([node.get('rotation', [0, 0, 0, 1])], float)), (n, 1, 1))
            t = at(*c['pos'], want) if 'pos' in c else np.tile(np.array(node.get('translation', [0, 0, 0]), float), (n, 1))
            R = R * np.array(node.get('scale', [1, 1, 1]), float)
            if i in s.parent: A, p = world(s.parent[i]); R, t = A @ R, p + np.einsum('nij,nj->ni', A, t)
            done[i] = (R, t); return done[i]
        return {b: world(i)[1].copy() for b, i in s.bone.items()}

    def numbers(s, k):
        a = s.js['accessors'][k]; v = s.js['bufferViews'][a['bufferView']]; kind, top = CTYPE[a['componentType']]; w = WIDTH[a['type']]
        d = np.frombuffer(s.bin, kind, a['count'] * w, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, w).astype(float)
        return d if top == 1 else np.maximum(d / top, -1)

    def inside(s):
        """The clips the .glb itself holds."""
        for a in s.js.get('animations', []):
            curves, end = {}, 0
            for c in a['channels']:
                i, kind = c['target'].get('node'), {'rotation': 'rot', 'translation': 'pos'}.get(c['target']['path'])
                if i not in s.need or not kind: continue
                t = s.numbers(a['samplers'][c['sampler']]['input'])[:, 0]; end = max(end, t[-1])
                curves.setdefault(i, {})[kind] = (t, s.numbers(a['samplers'][c['sampler']]['output']))
            yield a.get('name', ''), curves, float(end), '_Loop' in a.get('name', '')


def unity(path, rig):
    """(curves, seconds, loops) of one Unity text .anim. Only the bones that matter are read, so 100 MB takes about a second."""
    text = open(path, encoding='utf-8', errors='replace').read(); curves = {}
    for kind, sect, stop in (('rot', 'm_RotationCurves:', 'm_CompressedRotationCurves:'), ('pos', 'm_PositionCurves:', 'm_ScaleCurves:')):
        a = text.find('\n  ' + sect); b = text.find('\n  ' + stop, a)
        if a < 0: continue
        parts = re.split(r'\n    path: ?(\S*)', text[a:b if b > 0 else None])
        for body, where in zip(parts[::2], parts[1::2]):
            i = rig.hash.get(where.replace('path_', '')) if where.startswith('path_') else rig.hash.get(where, rig.hash.get(where.split('/')[-1]))
            if i is None or rig.nodes[i].get('name') == 'Main': continue
            k = np.array([[float(x or 0) for x in m] for m in KEYS.findall(body)])
            if len(k): curves.setdefault(i, {})[kind] = (k[:, 0], k[:, 1:5] * [1, -1, -1, 1] if kind == 'rot' else k[:, 1:4] * [-1, 1, 1])
    num = lambda key: float((re.search(r'\b%s: (\S+)' % key, text[text.find('m_AnimationClipSettings'):]) or [0, 0])[1])
    return curves, num('m_StopTime'), bool(num('m_LoopTime'))


def cycle(P, H, moving):
    """A walk or run on the spot, or one that travels: seconds of a step, length of a step and speed (hip heights) from the planted foot."""
    hips = P['Hips']; n = len(hips); go, plants = [], 0
    for side in ('Left', 'Right'):
        toe = P[side + 'Toes']; low = toe[:, 1] < toe[:, 1].min() + .035 * H
        v = np.gradient((toe - hips)[:, [0, 2]], axis=0) * F / H; go += list(np.linalg.norm(v[low], axis=1)); plants += 1
    speed = float(np.median(go)) if go else 0.0; step_s = n / F / plants
    if moving: speed = max(speed, float(np.linalg.norm((hips[-1] - hips[0])[[0, 2]])) / H / (n / F))
    return dict(step_s=round(step_s, 3), step=round(speed * step_s, 2), speed=round(speed, 2))


def entry(cid, P, n, H, toe, ref, loop, src):
    face = ic.forward(P, 'LeftUpperLeg', 'RightUpperLeg')[0]; a = float(np.arctan2(face[0], face[2]))
    if abs(a) > 2.0:                                                                         # a pack that looks the other way
        for b in P: P[b][:, 0] *= -1; P[b][:, 2] *= -1
    e, first = ic.describe(cid, P, n, H, toe, ref); e['loop'] = loop
    e['hands'] = round(float(np.median(np.linalg.norm(P['LeftHand'] - P['RightHand'], axis=1)) / H), 2)
    if loop and set(clip_tags.tags(e)) & {'walk', 'run', 'dash'}: e['cycle'] = cycle(P, H, e['travel'] > .5)
    return e, first


def read(sid, src):
    skip = re.compile(src.get('skip', '$^')); out, ref, seen = [], None, set()
    if src['kind'] == 'stock':
        import anims, fk
        own = os.path.join(REPO, 'assets/characters', src['hero'], src['hero'] + '_reset.res'); plain = anims.library
        if not os.path.isfile(own):    # no saved rest pose: Godot turns the bones of every hero the same way, so another hero's turns serve
            turns = [t for t in plain(os.path.join(REPO, 'assets/characters/welt/welt_reset.res'))['RESET']['tracks'] if t['type'] == 'rotation_3d']
            anims.library = lambda p: {'RESET': {'tracks': turns}} if p == own else plain(p)
        ch = fk.Char(src['hero']); anims.library = plain; ch.clips = anims.library(os.path.join(REPO, src['library'])); H = ch.gpos['Hips'][1]; toe = min(ch.gpos['LeftToes'][1], ch.gpos['RightToes'][1])
        for name in sorted(ch.clips, key=lambda k: not k.endswith('_Idle')):
            if skip.search(name): continue
            rot, pos, n = ch.sample(name); P = ch.fk(rot, pos, n, ic.BONES)[1]
            e, first = entry(sid + '/' + name, {b: P[b] for b in ic.BONES}, n, H, toe, ref, 'Idle' in name, src); ref = ref or first; out.append(e)
        return out
    rig = Rig(os.path.join(REPO, src['rig']), json.load(open(os.path.join(REPO, src['bonemap'])))['map'])
    if rig.missing: raise SystemExit('%s: the skeleton has no %s' % (sid, ', '.join(rig.missing)))
    if src['kind'] == 'glb': todo = [(name, lambda c=c, t=t, l=l: (c, t, l)) for name, c, t, l in rig.inside()]
    else: todo = [(clip_tags.name_of(p, src), lambda p=p: unity(p, rig)) for p in clip_tags.raw_files(src)]
    todo = [(re.sub(src.get('strip', '$^'), '', n), get) for n, get in todo]
    for name, get in sorted(todo, key=lambda x: not x[0].endswith('Ani_StandBy')):
        if skip.search(name) or 'Camera' in name: continue
        if name in seen: name += '_2'
        seen.add(name); curves, length, loop = get(); hips = rig.bone['Hips']
        if not any(rig.bone[b] in curves for b in ('LeftUpperLeg', 'RightUpperLeg')): continue          # hair and cloth only
        n = int(round(length * F)) + 1
        if n < 6: continue
        e, first = entry(sid + '/' + name, rig.pose(curves, n), n, rig.hip, rig.toe, ref, loop, src); ref = ref or first; out.append(e)
        print(' ', e['id'], e['length'], clip_tags.weapon(e), ' '.join(clip_tags.tags(e)), e.get('cycle', ''), flush=True)
    return out


if __name__ == '__main__':
    sources = clip_tags.SOURCES['sources']; files = {}
    for sid in sys.argv[1:] or list(sources): files.setdefault(sources[sid]['index'], []).append(sid)
    for file, sids in files.items():
        where = os.path.join(HERE, 'index', file); old = json.load(open(where)) if os.path.isfile(where) else []; new = []
        for sid in sids: new += read(sid, sources[sid])
        have = clip_tags.in_game_ids(); new = [e for e in new if e['id'] not in have]; keep = [e for e in old if e['id'].split('/')[0] not in sids]
        with open(where, 'w', encoding='utf-8') as f: json.dump(sorted(keep + new, key=lambda e: e['id']), f)
        print(file, len(keep + new), 'clips')
