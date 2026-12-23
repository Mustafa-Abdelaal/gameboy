"""C04 M2: how far, how fast and how high the hips travel in every clip of the character libraries.
Hips position track only (the import keeps the hips' position but drops Star Rail's top bone `Main`)."""
import sys, glob, math
sys.path.insert(0, 'docs/research/animation/results/B01-scripts')
import godot_res as g
rows = []
for f in sorted(glob.glob('assets/characters/**/*.res', recursive=True)):
    try: anims = g.animations(f)
    except Exception: continue
    for name, p in anims.items():
        pos = None
        for t, path, k in g.tracks(p):
            if t == 'position_3d' and path.split(':')[-1] in ('Hips', 'Root_M', 'mixamorig_Hips', 'hips'):
                n = len(k)//5; pos = ([k[i*5] for i in range(n)], [tuple(k[i*5+2:i*5+5]) for i in range(n)])
        if not pos or len(pos[0]) < 3: continue
        ts, ps = pos; L = p.get('length', ts[-1])
        # resample at 60 per second
        def at(t):
            for i in range(1, len(ts)):
                if ts[i] >= t:
                    a = (t-ts[i-1])/max(ts[i]-ts[i-1], 1e-9); return tuple(ps[i-1][j]+(ps[i][j]-ps[i-1][j])*a for j in range(3))
            return ps[-1]
        N = int(L*60)+1; s = [at(i/60) for i in range(N)]
        h = [math.hypot(q[0]-s[0][0], q[2]-s[0][2]) for q in s]
        sp = [math.hypot(s[i][0]-s[i-1][0], s[i][2]-s[i-1][2])*60 for i in range(1, N)]
        up = max(q[1] for q in s) - s[0][1]
        pk = max(range(len(sp)), key=lambda i: sp[i]) + 1 if sp else 0
        far = max(range(N), key=lambda i: h[i])
        rows.append((max(h), f.split('/')[2], name, N, far, h[-1], max(sp) if sp else 0, pk, up))
rows.sort(reverse=True)
print('char | clip | frames@60 | farthest hips travel m (frame) | end offset m | peak floor speed m/s (frame) | hips rise m')
for r in rows[:70]:
    print(f'{r[1]:13} {r[2]:34} {r[3]:4}  {r[0]:5.2f} ({r[4]:3})  {r[5]:5.2f}   {r[6]:5.2f} ({r[7]:3})   {r[8]:5.2f}')
print('clips measured:', len(rows), '; with travel > 0.5 m:', sum(r[0] > 0.5 for r in rows), '; > 1 m:', sum(r[0] > 1 for r in rows))
