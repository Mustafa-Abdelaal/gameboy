"""F01: split an ultimate clip into still holds, moving stretches and cuts (one-frame jumps).
Usage: GAMEBOY_REPO=<repo> F01_OUT=<seg_char.json> python3 -I segments.py <char> <clip> [...]
Body activity = sum over main bones of the local rotation change per frame (degrees per frame, 60 fps).
A cut is a frame where activity > 120 deg or the hips jump > 0.25 m in one frame (the body is re-placed for a new shot)."""
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, fk
from c02_measure import MAIN, EFF
cid = sys.argv[1]; ch = fk.Char(cid)
out = {}
for clip in sys.argv[2:]:
    if clip not in ch.clips: print('missing', cid, clip); continue
    rot, pos, n = ch.sample(clip)
    need = [b for b in MAIN if b in ch.parent]
    G, P = ch.fk(rot, pos, n, need)
    act = np.zeros(n)
    for b in need:
        if b in rot:
            q = rot[b]; act += np.array([0.0] + [fk.qangle(q[i-1], q[i]) for i in range(1, n)])
    hj = np.r_[0.0, np.linalg.norm(np.diff(P['Hips'], axis=0), axis=1)]
    cut = (act > 120) | (hj > 0.25)
    # hand/foot speed relative to hips (m/s), cut frames zeroed
    rel = {e: np.r_[0.0, np.linalg.norm(np.diff(P[e] - P['Hips'], axis=0), axis=1) * 60] for e in EFF}
    fast = np.max(np.array(list(rel.values())), axis=0); fast[cut] = 0
    a = act.copy(); a[cut] = 0
    sm = np.convolve(a, np.ones(5) / 5, mode='same')
    lab = np.where(cut, 'CUT', np.where(sm < 1.0, 'hold', np.where(sm < 8.0, 'slow', 'FAST')))
    runs = []; s = 0
    for i in range(1, n + 1):
        if i == n or lab[i] != lab[s]:
            runs.append((s, i - 1, lab[s], round(float(a[s:i].max()), 1), round(float(fast[s:i].max()), 1))); s = i
    # merge runs shorter than 4 frames into neighbours for printing (except cuts)
    print(f'== {cid} {clip}: {n-1} frames ({(n-1)/60:.2f} s); hold {np.mean(lab=="hold")*100:.0f}%, slow {np.mean(lab=="slow")*100:.0f}%, fast {np.mean(lab=="FAST")*100:.0f}%, cuts {int(cut.sum())}')
    for r in runs:
        if r[2] != 'CUT' and r[1] - r[0] < 3: continue
        print(f'  {r[0]:4d}-{r[1]:4d} ({r[0]/60:5.2f}-{r[1]/60:5.2f} s) {r[2]:4s} {r[1]-r[0]+1:4d} f  peak body {r[3]:6.1f} deg/f  peak hand/foot {r[4]:5.1f} m/s')
    pk = int(np.argmax(fast))
    print(f'  fastest hand/foot: frame {pk} ({pk/60:.2f} s) {fast[pk]:.1f} m/s')
    out[f'{cid}/{clip}'] = dict(frames=n - 1, labels=lab.tolist(), act=[round(x, 2) for x in a.tolist()], fast=[round(x, 2) for x in fast.tolist()], cuts=np.nonzero(cut)[0].tolist(), hipsY=[round(x, 3) for x in (P['Hips'][:, 1] - P['Hips'][0, 1]).tolist()])
json.dump(out, open(os.environ.get('F01_OUT', '/dev/null'), 'w'))
