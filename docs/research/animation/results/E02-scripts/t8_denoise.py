"""T8: cleaning jitter (as from video-to-motion or AI tools) without blunting the strike.
Saber's Ani_Skill01 (a Star Rail attack in the repo) gets seeded noise on every local bone rotation
(1.5 deg standard deviation per axis per frame). Then: Gaussian smoothing, a zero-phase Butterworth
low-pass (Blender's 'Butterworth Smooth' idea), and the One Euro filter (Casiez et al. 2012), which
smooths slow parts hard and fast parts little. Measured: jitter left (deg per frame^2 on the hand's
local path while it is slow), hand top speed and fast-part length against the clean clip."""
import sys, os, numpy as np, math
from scipy.signal import butter, filtfilt
sys.path.insert(0, os.path.dirname(__file__))
import fk, measure
from fk import qmul, qinv
c = fk.Char('saber'); clip = 'Ani_Skill01' if 'Ani_Skill01' in c.clips else sorted(c.clips)[0]
rot, pos, n = c.sample(clip)
REF = {}
def rotvec(q, key=None):  # (n,4) -> (n,3) rotation vectors (degrees) relative to the clip's first frame
    q = q.copy(); q0 = q[0] if key is None else REF[key]
    q = np.array([qmul(qinv(q0), x) for x in q])
    for i in range(1, len(q)):
        if np.dot(q[i], q[i-1]) < 0: q[i] = -q[i]
    return np.array([np.degrees(fk.qlog(x)) for x in q])
def from_rotvec(v, key=None):
    out = []
    for x in np.radians(v):
        a = np.linalg.norm(x)
        out.append(np.array([0, 0, 0, 1.0]) if a < 1e-12 else np.r_[x / a * math.sin(a / 2), math.cos(a / 2)])
    q0 = REF[key]
    return np.array([qmul(q0, x) for x in out])
def hand_track(r):
    G, P = c.fk(r, pos, n, bones=['RightHand'])
    return P['RightHand'] - P['Hips']
def stats(h, ref):
    sp = np.r_[np.linalg.norm(np.diff(h, axis=0), axis=1) * 60, 0]; f0 = int(np.argmax(sp))
    on, off = measure.onset(sp, f0), measure.offset(sp, f0)
    acc = np.linalg.norm(np.diff(h, 2, axis=0), axis=1) * 100  # cm per frame^2
    spr = np.r_[np.linalg.norm(np.diff(ref, axis=0), axis=1) * 60, 0]
    slow = spr[1:-1] < 0.5  # where the clean hand is slow (< 0.5 m/s)
    return sp[f0], off - on + 1, float(np.sqrt(np.mean(acc[slow] ** 2)))
def one_euro(x, fps=60.0, mincut=1.0, beta=0.05, dcut=1.0):
    def alpha(cut): te = 1.0 / fps; tau = 1.0 / (2 * math.pi * cut); return 1.0 / (1.0 + tau / te)
    y = np.zeros_like(x); y[0] = x[0]; dx_prev = np.zeros(x.shape[1])
    for i in range(1, len(x)):
        dx = (x[i] - x[i-1]) * fps; a_d = alpha(dcut); dx_hat = a_d * dx + (1 - a_d) * dx_prev
        cut = mincut + beta * np.abs(dx_hat); a = alpha(cut)  # per axis
        y[i] = a * x[i] + (1 - a) * y[i-1]; dx_prev = dx_hat
    return y
def one_euro_zero_phase(x, **kw):  # forward and backward, averaged, so the strike is not delayed
    return 0.5 * (one_euro(x, **kw) + one_euro(x[::-1], **kw)[::-1])
clean = hand_track(rot)
rng = np.random.default_rng(7)
for b, q in rot.items(): REF[b] = q[0]
def small(v):
    a = np.radians(np.linalg.norm(v)); ax = v / max(np.linalg.norm(v), 1e-12)
    return np.r_[ax * math.sin(a / 2), math.cos(a / 2)]
noisy_rot = {b: np.array([qmul(q[i], small(rng.normal(0, 1.5, 3))) for i in range(n)]) for b, q in rot.items()}
print(f"clip {clip}, {n} frames")
rows = [('clean', rot), ('noisy (1.5 deg)', noisy_rot)]
def cont(q):
    q = q.copy()
    for i in range(1, len(q)):
        if np.dot(q[i], q[i-1]) < 0: q[i] = -q[i]
    return q
def filt_all(fn):
    out = {}
    for b, q in noisy_rot.items():
        y = fn(cont(q)); out[b] = y / np.linalg.norm(y, axis=1, keepdims=True)
    return out
for sig in (1.0, 2.0):
    k = np.exp(-0.5 * (np.arange(-4*int(sig+1), 4*int(sig+1)+1) / sig) ** 2); k /= k.sum()
    rows.append((f'Gaussian sigma {sig} frames', filt_all(lambda v: np.stack([np.convolve(np.pad(v[:, d], len(k)//2, mode="edge"), k, "valid") for d in range(v.shape[1])], 1))))
for cut in (12.0, 8.0, 5.0):
    b, a = butter(4, cut / 30.0)
    rows.append((f'Butterworth 4th order, {cut:.0f} Hz, zero-phase', filt_all(lambda v: filtfilt(b, a, v, axis=0, padtype='odd', padlen=30))))
for mc, be in ((1.0, 0.5), (1.0, 2.0), (2.0, 1.0), (1.0, 5.0)):
    rows.append((f'One Euro min {mc} Hz, beta {be}, zero-phase', filt_all(lambda v: one_euro_zero_phase(v, mincut=mc, beta=be))))
for lab, r in rows:
    pk, burst, jit = stats(hand_track(r), clean)
    print(f"{lab:44} hand top {pk:5.1f} m/s, fast part {burst:2d} f, jitter while slow {jit:5.2f} cm/frame^2")
# the same filters on the CLEAN clip: how much of the speed loss is the filter alone
print('-- same filters on the clean clip --')
noisy_rot_backup = noisy_rot
noisy_rot = rot
b8, a8 = butter(4, 8 / 30.0); b12, a12 = butter(4, 12 / 30.0)
for lab, fn in [('Butterworth 12 Hz', lambda v: filtfilt(b12, a12, v, axis=0, padtype='odd', padlen=30)),
                ('Butterworth 8 Hz', lambda v: filtfilt(b8, a8, v, axis=0, padtype='odd', padlen=30)),
                ('One Euro min 1 Hz, beta 5', lambda v: one_euro_zero_phase(v, mincut=1.0, beta=5.0)),
                ('One Euro min 1 Hz, beta 20', lambda v: one_euro_zero_phase(v, mincut=1.0, beta=20.0))]:
    pk, burst, jit = stats(hand_track(filt_all(fn)), clean)
    print(f"{lab:44} hand top {pk:5.1f} m/s, fast part {burst:2d} f, jitter while slow {jit:5.2f}")
noisy_rot = noisy_rot_backup
for lab, fn in [('noisy: One Euro min 1 Hz, beta 20', lambda v: one_euro_zero_phase(v, mincut=1.0, beta=20.0)),
                ('noisy: One Euro min 0.5 Hz, beta 20', lambda v: one_euro_zero_phase(v, mincut=0.5, beta=20.0))]:
    pk, burst, jit = stats(hand_track(filt_all(fn)), clean)
    print(f"{lab:44} hand top {pk:5.1f} m/s, fast part {burst:2d} f, jitter while slow {jit:5.2f}")
