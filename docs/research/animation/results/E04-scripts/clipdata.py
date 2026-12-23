"""E04 research (own code): load Star Rail clips from the gameboy repo without Godot, sample them at 60 frames a
second, apply planted faults, and run forward kinematics (fast, vectorised). Reads files only.
Quaternions are (x, y, z, w), as in fk.py (A06 research code, copied here)."""
import os, re, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fk

REPO = os.environ.get('GAMEBOY_REPO', '/home/claude/gameboy')
FPS = 60.0
MAIN = ['Hips', 'Spine', 'Chest', 'UpperChest', 'Neck', 'Head',
        'LeftShoulder', 'LeftUpperArm', 'LeftLowerArm', 'LeftHand',
        'RightShoulder', 'RightUpperArm', 'RightLowerArm', 'RightHand',
        'LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot', 'LeftToes',
        'RightUpperLeg', 'RightLowerLeg', 'RightFoot', 'RightToes']
ARMS_SPINE = ['Spine', 'Chest', 'UpperChest', 'Neck', 'Head', 'LeftUpperArm', 'LeftLowerArm', 'LeftHand',
              'RightUpperArm', 'RightLowerArm', 'RightHand']
ENDS = ['LeftHand', 'RightHand', 'LeftToes', 'RightToes', 'LeftFoot', 'RightFoot', 'Head', 'Hips']


# ---------------------------------------------------------------- vectorised quaternion maths
def qmul(a, b):
    x1, y1, z1, w1 = np.moveaxis(a, -1, 0)
    x2, y2, z2, w2 = np.moveaxis(b, -1, 0)
    return np.stack([w1*x2 + x1*w2 + y1*z2 - z1*y2, w1*y2 - x1*z2 + y1*w2 + z1*x2,
                     w1*z2 + x1*y2 - y1*x2 + z1*w2, w1*w2 - x1*x2 - y1*y2 - z1*z2], -1)


def qrot(q, v):
    u = q[..., :3]; w = q[..., 3:4]
    t = 2.0 * np.cross(u, v)
    return v + w * t + np.cross(u, t)


def qnorm(q):
    return q / np.linalg.norm(q, axis=-1, keepdims=True)


def align(q):
    """Make neighbouring quaternions the same sign (same turn, no long way round)."""
    q = q.copy()
    for i in range(1, len(q)):
        if np.dot(q[i], q[i-1]) < 0:
            q[i] = -q[i]
    return q


def step_deg(q):
    """Turn between neighbouring frames, degrees, length n-1."""
    d = np.abs(np.sum(q[1:] * q[:-1], -1))
    return np.degrees(2 * np.arccos(np.clip(d, 0, 1)))


def axis_angle_deltas(q):
    """Per-frame turn as a vector (axis * angle, radians), in the parent frame, length n-1."""
    rel = qmul(q[1:], q[:-1] * np.array([-1, -1, -1, 1]))
    rel = np.where(rel[..., 3:4] < 0, -rel, rel)
    s = np.linalg.norm(rel[..., :3], axis=-1, keepdims=True)
    ang = 2 * np.arctan2(s, rel[..., 3:4])
    return np.where(s > 1e-12, rel[..., :3] / np.maximum(s, 1e-12) * ang, 0.0)


def slerp_arr(a, b, u):
    d = np.sum(a * b, -1, keepdims=True)
    b = np.where(d < 0, -b, b); d = np.abs(d)
    th = np.arccos(np.clip(d, 0, 1)); s = np.sin(th)
    small = s < 1e-6
    wa = np.where(small, 1 - u, np.sin((1 - u) * th) / np.where(small, 1, s))
    wb = np.where(small, u, np.sin(u * th) / np.where(small, 1, s))
    return qnorm(wa * a + wb * b)


def resample(arr, times_new, is_quat):
    """Linear (or slerp) resample of an array sampled at 60 fps onto new times (in frames)."""
    n = len(arr)
    t = np.clip(times_new, 0, n - 1)
    i0 = np.floor(t).astype(int); i1 = np.minimum(i0 + 1, n - 1); u = (t - i0)[:, None]
    if is_quat:
        return slerp_arr(arr[i0], arr[i1], u)
    return arr[i0] * (1 - u) + arr[i1] * u


# ---------------------------------------------------------------- characters and clips
_CHARS = {}


def char(cid):
    if cid not in _CHARS:
        _CHARS[cid] = fk.Char(cid)
    return _CHARS[cid]


def catalog():
    """(moment, character, clip) from content/shared_moves/catalog.tres, plus the same clip names on other Star Rail
    characters in the repo (as tools/anim/measure_clips.gd does)."""
    txt = open(f'{REPO}/content/shared_moves/catalog.tres').read()
    rows = []
    for b in txt.split('[sub_resource'):
        m = re.search(r'moment = &"(\w+)"', b); s = re.search(r'source = "([^"]+)"', b)
        if m and s and '/' in s.group(1):
            c, clip = s.group(1).split('/', 1)
            if c != 'stock':
                rows.append((m.group(1), c, clip))
    byname = {}
    for mo, c, clip in rows:
        byname.setdefault(clip, mo)
    extra = []
    for c in ('phainon', 'gilgamesh', 'flame_reaver'):
        p = f'{REPO}/assets/characters/{c}/{c}_imported.res'
        if os.path.exists(p) and os.path.exists(f'{REPO}/assets/characters/{c}/{c}_reset.res'):
            try:
                ch = char(c)
            except Exception as e:  # a model the reader cannot handle
                print('skip', c, e, file=sys.stderr); continue
            for clip in ch.clips:
                if clip in byname:
                    extra.append((byname[clip], c, clip))
    return rows + extra


def sample(cid, clip):
    """dict bone -> (n,4) local quats (aligned), hips local position (n,3), n."""
    ch = char(cid)
    rot, pos, n = ch.sample(clip)
    rot = {b: align(qnorm(np.asarray(v, float))) for b, v in rot.items()}
    pos = {b: np.asarray(v, float) for b, v in pos.items()}
    return rot, pos, n


def fk_fast(cid, rot, pos, n, bones=ENDS):
    ch = char(cid)
    keep = set()
    for b in bones:
        while b:
            keep.add(b); b = ch.parent[b]
    need = [b for b in ch.order if b in keep]
    G = {}; P = {}
    for b in need:
        p = ch.parent[b]
        lr = rot[b] if b in rot else np.tile(ch.rest_rot.get(b, np.array([0, 0, 0, 1.0])), (n, 1))
        lp = pos[b] if b in pos else np.tile(ch.lpos[b], (n, 1))
        if p is None:
            G[b] = lr; P[b] = lp
        else:
            G[b] = qmul(G[p], lr); P[b] = P[p] + qrot(G[p], lp)
    return G, P


# ---------------------------------------------------------------- planted faults (all on the sampled data)
def fault(kind, rot, pos, n, rng):
    """Returns (rot, pos, n, info). Each fault copies the data; the original is not changed."""
    rot = {b: v.copy() for b, v in rot.items()}; pos = {b: v.copy() for b, v in pos.items()}
    info = ''
    if kind == 'robotic':      # keep a pose every 10 frames, join them in straight lines at even speed
        keys = np.arange(0, n, 10.0)
        if keys[-1] != n - 1:
            keys = np.append(keys, n - 1)
        t = np.arange(n, dtype=float)
        seg = np.searchsorted(keys, t, side='right') - 1; seg = np.clip(seg, 0, len(keys) - 2)
        u = ((t - keys[seg]) / (keys[seg + 1] - keys[seg]))[:, None]
        for b in rot:
            k = rot[b][keys.astype(int)]
            rot[b] = slerp_arr(k[seg], k[seg + 1], u)
        for b in pos:
            k = pos[b][keys.astype(int)]
            pos[b] = k[seg] * (1 - u) + k[seg + 1] * u
    elif kind == 'mushy':      # heavy smoothing (Gaussian, sigma 3 frames), like over-filtered capture or import
        sig = 3.0; r = np.arange(-9, 10); w = np.exp(-0.5 * (r / sig) ** 2); w /= w.sum()
        def sm(a):
            pad = np.concatenate([np.repeat(a[:1], 9, 0), a, np.repeat(a[-1:], 9, 0)])
            return np.stack([np.convolve(pad[:, j], w, mode='valid') for j in range(a.shape[1])], 1)
        for b in rot:
            rot[b] = qnorm(sm(rot[b]))
        for b in pos:
            pos[b] = sm(pos[b])
    elif kind == 'slow':       # play 1.5 times slower (floaty)
        m = int(round((n - 1) * 1.5)) + 1; t = np.linspace(0, n - 1, m)
        for b in rot:
            rot[b] = resample(rot[b], t, True)
        for b in pos:
            pos[b] = resample(pos[b], t, False)
        n = m
    elif kind == 'jitter':     # 0.7 degree random wobble on every frame of every main bone (noisy capture, fighting helpers)
        for b in MAIN:
            if b in rot:
                ax = rng.normal(size=(n, 3)); ax /= np.linalg.norm(ax, axis=1, keepdims=True)
                ang = np.radians(rng.normal(0, 0.7, size=(n, 1)))
                dq = np.concatenate([ax * np.sin(ang / 2), np.cos(ang / 2)], 1)
                rot[b] = qmul(rot[b], dq)
    elif kind == 'pop':        # one bone jumps 30 degrees for one frame at a moving moment
        cands = [b for b in ARMS_SPINE if b in rot]
        b = cands[rng.integers(len(cands))]
        f = int(rng.integers(5, n - 5))
        ax = rng.normal(size=3); ax /= np.linalg.norm(ax); a = np.radians(30)
        rot[b][f] = qmul(rot[b][f], np.concatenate([ax * np.sin(a / 2), [np.cos(a / 2)]]))
        info = f'{b}@{f}'
    elif kind == 'snap':       # one bone jumps 30 degrees in one frame and stays there (missing blend, bad key)
        cands = [b for b in ARMS_SPINE if b in rot]
        b = cands[rng.integers(len(cands))]
        f = int(rng.integers(5, n - 5))
        ax = rng.normal(size=3); ax /= np.linalg.norm(ax); a = np.radians(30)
        dq = np.concatenate([ax * np.sin(a / 2), [np.cos(a / 2)]])
        rot[b][f:] = qmul(rot[b][f:], dq)
        info = f'{b}@{f}'
    elif kind == 'twos':       # hold every pose for two frames (looks like dropped frames)
        idx = (np.arange(n) // 2) * 2
        for b in rot:
            rot[b] = rot[b][idx]
        for b in pos:
            pos[b] = pos[b][idx]
    elif kind == 'glide':      # whole body slides 0.6 m/s sideways for 0.5 s (feet skate)
        # Applied by the caller to the world positions after forward kinematics (exact, whatever the root's scale):
        # offset x = 0.3 m * clip((frame - f0) / 30, 0, 1).
        f0 = int(rng.integers(0, max(1, n - 30)))
        info = f0
    return rot, pos, n, info
