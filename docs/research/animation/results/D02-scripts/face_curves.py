"""Per-frame change of Welt's face from the neutral clip, by region, for each clip of a face library.
python3 -I face_curves.py <face.res>   prints frame, time and mean bone movement (mm) per region."""
import sys, math, bisect
sys.path.insert(0, __file__.rsplit('/',1)[0])
import godot_res as g
REG = {'brow': ('brow',), 'lids': ('eyeup','eyedn','eyeconner'), 'mouth': ('lip','mouth','Jaw','Teeth','tongue')}
def pos_tracks(clip):
    out = {}
    for typ, path, keys in g.tracks(clip):
        if typ != 'position_3d': continue
        arr = list(keys); rows = [arr[i:i+5] for i in range(0, len(arr), 5)]
        out[path.split(':')[-1]] = rows
    return out
def sample(rows, t):
    ts = [r[0] for r in rows]; i = bisect.bisect_right(ts, t) - 1
    if i < 0: return rows[0][2:]
    if i >= len(rows)-1: return rows[-1][2:]
    a, b = rows[i], rows[i+1]; u = (t-a[0])/(b[0]-a[0]) if b[0]>a[0] else 0
    return [a[k]+(b[k]-a[k])*u for k in (2,3,4)]
lib = g.animations(sys.argv[1])
neu = pos_tracks(lib['neutral'])
base = {b: sample(r, 0.0) for b, r in neu.items()}
for name, clip in lib.items():
    tr = pos_tracks(clip); L = clip.get('length', 0)
    print(f'== {name}  length {L:.3f}s  ({round(L*60)} frames at 60)')
    n = round(L*60)
    for f in range(0, n+1, 1 if n <= 40 else 4):
        t = f/60; line = []
        for reg, keys in REG.items():
            ds = [math.dist(sample(r, t), base[b]) for b, r in tr.items() if b in base and any(k in b for k in keys)]
            line.append(f'{reg} {1000*sum(ds)/max(len(ds),1):5.2f}/{1000*max(ds or [0]):5.2f}')
        print(f'  f{f:3d} t={t:5.3f}  ' + '  '.join(line))
