"""G08: build a searchable index of clips. Every clip gets numbers plus a plain sentence. Only reads the clips.
  python -I index_clips.py <out.json> game <character> [...]      clips in assets/characters/<id>/<id>_imported.res
  python -I index_clips.py <out.json> bvh <source name> <files.bvh ...>
GAMEBOY_REPO must point at the repo for "game". Needs numpy. All lengths are divided by standing hip height."""
import sys, os, json, re
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'docs/research/animation/results/E05-scripts'))   # fk.py and friends live there
try:
    import numpy as np
except ImportError:    # words() and LIMB work without it (index_own.py)
    np = None
F = 60
LIMB = {'R hand': 'RightHand', 'L hand': 'LeftHand', 'R foot': 'RightFoot', 'L foot': 'LeftFoot'}
BONES = ['Hips', 'Chest', 'Neck', 'Head', 'LeftHand', 'RightHand', 'LeftFoot', 'RightFoot', 'LeftToes', 'RightToes', 'LeftUpperArm',
         'RightUpperArm', 'LeftUpperLeg', 'RightUpperLeg', 'LeftLowerLeg', 'RightLowerLeg']
BVH = dict(Hips='Hips', Chest='Spine1', Neck='Neck', Head='Head', LeftHand='LeftHand', RightHand='RightHand', LeftFoot='LeftFoot', RightFoot='RightFoot',
           LeftToes='LeftToeBase', RightToes='RightToeBase', LeftUpperArm='LeftArm', RightUpperArm='RightArm', LeftUpperLeg='LeftUpLeg',
           RightUpperLeg='RightUpLeg', LeftLowerLeg='LeftLeg', RightLowerLeg='RightLeg')

def r(v, n=2): return round(float(v), n) if n else int(round(float(v)))
def yaw(v): return np.degrees(np.arctan2(v[..., 0], v[..., 2]))          # 0 = forward, + = toward its left
def runs(mask, least=1):
    out, a = [], None
    for i, m in enumerate(list(mask) + [False]):
        if m and a is None: a = i
        if not m and a is not None:
            if i - a >= least: out.append((a, i - 1))
            a = None
    return out

def forward(P, left, right):
    side = P[left] - P[right]; f = np.stack([-side[:, 2], 0 * side[:, 0], side[:, 0]], 1)   # up x ... : left x up = forward
    return f / np.maximum(np.linalg.norm(f, axis=1), 1e-6)[:, None]

def read_bvh(path):
    head, data = open(path, encoding='latin1').read().split('MOTION'); tok = head.split(); names, par, off, chan, stack, i = [], [], [], [], [], 0
    cur = -1
    while i < len(tok):
        t = tok[i]
        if t in ('ROOT', 'JOINT', 'End'): names.append(tok[i + 1] if t != 'End' else '_end%d' % len(names)); par.append(cur); off.append(None); chan.append([]); new = len(names) - 1; i += 2
        elif t == '{': stack.append(cur); cur = new; i += 1
        elif t == '}': cur = stack.pop(); i += 1
        elif t == 'OFFSET': off[cur] = np.array([float(x) for x in tok[i + 1:i + 4]]); i += 4
        elif t == 'CHANNELS': n = int(tok[i + 1]); chan[cur] = tok[i + 2:i + 2 + n]; i += 2 + n
        else: i += 1
    lines = data.strip().splitlines(); dt = float(lines[1].split(':')[1]); M = np.array([[float(x) for x in l.split()] for l in lines[2:] if l.strip()])[2:]
    n = int((len(M) - 1) * dt * F) + 1; M = M[np.minimum((np.arange(n) / F / dt).round().astype(int), len(M) - 1)]
    W, R, c = [], [], 0
    for j in range(len(names)):
        L = np.tile(np.eye(3), (n, 1, 1)); t = np.tile(off[j], (n, 1)).astype(float)
        for ch in chan[j]:
            v = M[:, c]; c += 1; ax = 'XYZ'.index(ch[0])
            if 'position' in ch: t[:, ax] = v; continue
            a = np.radians(v); q = np.tile(np.eye(3), (n, 1, 1)); x, y = (ax + 1) % 3, (ax + 2) % 3
            q[:, x, x] = q[:, y, y] = np.cos(a); q[:, x, y] = -np.sin(a); q[:, y, x] = np.sin(a); L = L @ q
        p = par[j]
        W.append(t if p < 0 else W[p] + np.einsum('nij,nj->ni', R[p], t)); R.append(L if p < 0 else R[p] @ L)
    P = {b: W[names.index(k)].copy() for b, k in BVH.items()}
    base = min(np.percentile(P['LeftToes'][:, 1], 5), np.percentile(P['RightToes'][:, 1], 5))
    for b in P: P[b][:, 1] -= base
    f = forward(P, 'LeftUpperLeg', 'RightUpperLeg')[0]; a = np.arctan2(f[0], f[2]); c, s = np.cos(-a), np.sin(-a)     # face +z at frame 0
    for b in P: x, z = P[b][:, 0].copy(), P[b][:, 2].copy(); P[b][:, 0], P[b][:, 2] = c * x + s * z, -s * x + c * z
    leg = lambda a, b: np.linalg.norm(P[a][0] - P[b][0])
    H = leg('LeftUpperLeg', 'LeftLowerLeg') + leg('LeftLowerLeg', 'LeftFoot') + np.percentile(P['LeftFoot'][:, 1], 5)
    return P, n, H, 0.0

def level(y, i, P, H):
    if y > P['Head'][i][1] + .08 * H: return 'overhead'
    if y > P['Neck'][i][1] - .05 * H: return 'head'
    if y > P['Hips'][i][1] + .12 * H: return 'chest'
    if y > .75 * P['Hips'][i][1]: return 'waist'
    return 'knee' if y > .35 * H else 'floor'

def describe(cid, P, n, H, toe, ref=None):
    hips = P['Hips']; ank = min(P['LeftFoot'][:, 1].min(), P['RightFoot'][:, 1].min())
    spd = {k: np.concatenate([[0], np.linalg.norm(np.diff(P[b] - hips, axis=0), axis=1)]) * F / H for k, b in LIMB.items()}
    top = np.max(list(spd.values()), axis=0); limit = max(4.0, .45 * top.max()); blows = []
    for a, b in runs(top > limit):
        i = a + int(np.argmax(top[a:b + 1])); limb = max(spd, key=lambda q: spd[q][i]); s = spd[limb]; c = i
        while c < n - 1 and s[c] > .35 * s[i]: c += 1
        if blows and i - blows[-1]['f'] < 10:
            if top[i] <= blows[-1]['v']: continue
            blows.pop()
        blows.append(dict(f=i, c=c, v=float(top[i]), limb=limb))
    hf, cf = forward(P, 'LeftUpperLeg', 'RightUpperLeg'), forward(P, 'LeftUpperArm', 'RightUpperArm')
    up = P['Neck'] - hips; up /= np.linalg.norm(up, axis=1)[:, None]
    lean = np.degrees(np.arcsin(np.clip((up * hf).sum(1), -1, 1))); tilt = np.degrees(np.arccos(np.clip(up[:, 1], -1, 1)))
    turn = np.degrees(np.unwrap(np.radians(yaw(hf)))); feet = np.linalg.norm((P['LeftFoot'] - P['RightFoot'])[:, [0, 2]], axis=1) / H
    air = runs((np.minimum(P['LeftToes'][:, 1], P['RightToes'][:, 1]) - toe) / H > .07, 4)
    drop = 1 - (hips[:, 1] - max(ank, 0)) / (H - max(ank, 0)); still = runs(top < .35, 8)
    def state(i):
        d = drop[i]; h = 'lying' if tilt[i] > 60 and d > .55 else 'in the air' if any(a <= i <= b for a, b in air) else 'tumbling' if tilt[i] > 75 else 'kneel-low' if d > .42 else 'deep crouch' if d > .25 else 'bent knees' if d > .10 else 'upright'
        return dict(height=h, drop=r(d), lean=r(lean[i], 0), feet=r(feet[i]), chest_yaw=r(yaw(cf[i]), 0),
                    R_hand=level(P['RightHand'][i][1], i, P, H), L_hand=level(P['LeftHand'][i][1], i, P, H))
    hits = []
    for b in blows:
        bone = LIMB[b['limb']]; s, c = max(0, b['f'] - 6), b['c']; rel = P[bone] - hips; lo = max(0, b['f'] - 8)
        peak = lo + int(np.argmax(rel[lo:c + 1, 1])); high = level(P[bone][peak][1], peak, P, H); d = rel[c] - rel[s]; m = np.abs(d) / max(np.abs(d).max(), 1e-6)
        kind = 'arm swing' if 'hand' in b['limb'] else 'step' if high == 'floor' else 'kick'
        way = [w for w, ok in [('up', d[1] > 0 and m[1] > .5), ('down', d[1] < 0 and m[1] > .5), ('to its left', d[0] > 0 and m[0] > .5), ('to its right', d[0] < 0 and m[0] > .5),
               ('forward', d[2] > 0 and m[2] > .5), ('back', d[2] < 0 and m[2] > .5)] if ok]
        hold = next((y - x + 1 for x, y in runs(top < .12 * b['v'], 3) if c - 1 <= x < c + 12), 0)
        hits.append(dict(kind=kind, limb=b['limb'], way=way, highest=high, ends=level(P[bone][c][1], c, P, H), fast=r(b['f'] / F), contact=r(c / F), speed=r(b['v'], 1),
                         reach=r(np.linalg.norm(rel[c][[0, 2]]) / H), hold=r(hold / F), pose=state(c)))
    gap = lambda i: r(max(np.linalg.norm(P[b][i] - hips[i] - ref[b]) / H for b in LIMB.values())) if ref else None
    e = dict(id=cid, length=r(n / F), blows=hits, start=state(0), end=state(n - 1), start_gap=gap(0), end_gap=gap(n - 1), lowest=dict(t=r(np.argmax(drop) / F), **state(int(np.argmax(drop)))),
             air=[dict(t0=r(a / F), t1=r(b / F), rise=r((hips[a:b + 1, 1].max() - hips[max(a - 1, 0), 1]) / H)) for a, b in air], turn=r(turn.max() - turn.min(), 0), tilt=r(tilt.max(), 0),
             travel=r(np.linalg.norm(hips[:, [0, 2]] - hips[0, [0, 2]], axis=1).max() / H), forward=r((hips[-1, 2] - hips[0, 2]) / H), still_share=r((top < .35).mean()), still=[[r(a / F), r(b / F)] for a, b in still],
             lean_max=r(lean.max(), 0), lean_min=r(lean.min(), 0), peak=r(top.max(), 1))
    e['words'] = words(e); return e, {b: P[b][0] - hips[0] for b in LIMB.values()}

def words(e):
    st = lambda s: s['height'] + (f", leaning {'forward' if s['lean'] > 0 else 'back'} {abs(s['lean'])}" if abs(s['lean']) > 12 else '') + (', feet wide' if s['feet'] > .6 else '')
    t = [f"{e['length']} s.", f"Starts {st(e['start'])}."]
    if not e['blows']: t.append('Slow, no fast beat.' if e['still_share'] < .6 else 'Mostly still.')
    for i, b in enumerate(e['blows'], 1):
        t.append(f"Beat {i}: {b['limb']} {b['kind']} {' and '.join(b['way']) or 'short'}, highest {b['highest']}, ends {b['ends']} at {b['contact']} s, body {st(b['pose'])}" + (f", held {b['hold']} s." if b['hold'] >= .1 else '.'))
    for a in e['air']: t.append(f"Off the floor {a['t0']} to {a['t1']} s, hips up {a['rise']}.")
    if e['turn'] > 150: t.append(f"Turns {e['turn']} degrees.")
    if e['tilt'] > 75: t.append(f"Body tips over ({e['tilt']} degrees).")
    if e['travel'] > .5: t.append(f"Travels {e['travel']} hip heights ({'forward' if e['forward'] > .3 else 'backward' if e['forward'] < -.3 else 'sideways or returns'}).")
    if e['lowest']['drop'] > .1: t.append(f"Lowest at {e['lowest']['t']} s, {st(e['lowest'])}.")
    return ' '.join(t + [f"Ends {st(e['end'])}."])

if __name__ == '__main__':
    out = []
    if sys.argv[2] == 'bvh':
        for f in sys.argv[4:]:
            try: out.append(describe(sys.argv[3] + '/' + os.path.basename(f)[:-4], *read_bvh(f))[0])
            except Exception as x: print('skip', f, type(x).__name__, x, file=sys.stderr)
    else:
        import fk
        for c in sys.argv[3:]:
            ch = fk.Char(c); ref = None
            for name in sorted(ch.clips, key=lambda k: not k.endswith('Ani_StandBy')):
                rot, pos, n = ch.sample(name); P = ch.fk(rot, pos, n, BONES)[1]; toe = min(ch.gpos['LeftToes'][1], ch.gpos['RightToes'][1])
                e, first = describe(f'{c}/{name}', {b: P[b] for b in BONES}, n, ch.gpos['Hips'][1], toe, ref); out.append(e); ref = ref or first
    json.dump(out, open(sys.argv[1], 'w')); print(len(out), 'clips')
