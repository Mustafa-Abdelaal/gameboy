"""H01 scratch test on Alice's own model. usage: python3 face_test.py <folder with H05's facelab.py> <repo> <beats.json> <out folder>
1 how far the skin moves on each frame, today against the H01 beats   2 how big a pixel is on her face   3 picture strips"""
import sys, json, os; sys.path[:0] = [sys.argv[1], os.path.dirname(os.path.abspath(__file__))]
import numpy as np, face_beat as FB
from facelab import Face, sheet
f = Face(sys.argv[2], 'alice'); doc = json.load(open(sys.argv[3])); out = sys.argv[4]
mix = {k: {s: w for s, w in v.items() if s != 'times'} for k, v in {
 'smile': dict(Mouth_Smile02=.9, Eye_Lowereyelid=.8, Brow_Smily_L=1, Brow_Smily_R=1),
 'surprise': dict(Mouth_A01=1, Mouth_Line01=-.8, Eye_Ha=1.5, Eye_Tired=-1, Brow_Up_L=1.4, Brow_Up_R=1.4),
 'anger': dict(Mouth_Angry02=.8, Eye_Hostility=.9, Brow_Angry_L=1, Brow_Angry_R=1),
 'pain': dict(Mouth_Angry03=.7, Eye_WinkC_L=.35, Eye_WinkC_R=1, Brow_Trouble_L=1, Brow_Trouble_R=1),
 'smug': dict(Mouth_Doya02=.8, Eye_Jito=.55, Brow_Up_L=.8, Brow_Down_R=.5)}.items()}
P = [p for p in f.prims if p['tg']]
def skin(w):
    r = []
    for p in P:
        v = np.zeros_like(p['pos'])
        for s, x in w.items():
            if s in p['tg'] and x: v = v+x*p['tg'][s]
        r.append(v)
    return np.concatenate(r)*1000
beats = {b['beat']: b for b in doc['beats']}
nb = lambda b: {k: v for k, v in b.items() if k not in ('blink_at', 'drift')}
print('1. The start of a face: the most any skin point moves in one frame, and frames on which something moves at least 0.3 mm')
print(f"{'moment':10s} {'today mm':>9s} {'frames':>7s} {'share of the whole change on the busiest frame':>48s} | {'step 1':>7s} {'frames':>7s} {'share':>6s} | {'H01 mm':>7s} {'frames':>7s} {'share':>6s}")
STEP1 = {'smile': 18, 'surprise': 8, 'anger': 16, 'smug': 21}   # step 1: today's straight fade, only longer (frames)
for n, t in mix.items():
    if n == 'pain': continue
    b = nb(beats[n]); r = []
    for fn, N in ((lambda x: FB.today(t, x), 6), (lambda x: FB.today(t, x*4.8/STEP1[n]), STEP1[n]), (lambda x: FB.sample(b, x)[0], b['hold'][0]+1)):
        S = [skin(fn(x)) for x in range(N+1)]; d = [np.linalg.norm(q-p, axis=1) for p, q in zip(S, S[1:])]
        tot = np.linalg.norm(S[-1]-S[0], axis=1).sum()
        r += [max(x.max() for x in d), sum(x.max() >= .3 for x in d), max(x.sum() for x in d)/tot]
    print(f'{n:10s} {r[0]:9.1f} {r[1]:7d} {r[2]*100:47.0f}% | {r[3]:7.1f} {r[4]:7d} {r[5]*100:5.0f}% | {r[6]:7.1f} {r[7]:7d} {r[8]*100:5.0f}%')
q = [p for p in f.prims if p['name'] == 'Face'][0]['pos']; h = (q[:, 1].max()-q[:, 1].min())*1000
print(f'\n2. How far things move on screen. Face size = pixels for 200 mm, the size report D02 calls a face (32 = fixed battle camera, 71 = contact push-in). Her face skin alone is {h:.0f} mm high.'); h = 200
nose = np.array([0, 0, 0.0]); nose = q[q[:, 2].argmax()]; ax = f.anchor
r = np.linalg.norm((nose-ax)[[0, 2]])*1000; rn = np.linalg.norm((nose-ax)[1:])*1000
print(f'   nose tip to the neck joint: {r:.0f} mm across, so 1 degree of turn moves the nose tip {r*np.pi/180:.1f} mm; 1 degree of nod {rn*np.pi/180:.1f} mm')
S = lambda s, w: np.linalg.norm(skin({s: w}), axis=1).max()
items = [('smile swell of 6 % (Mouth_Smile02 .9)', S('Mouth_Smile02', .9*.06)), ('brow swell of 5 % (Brow_Up 1)', S('Brow_Up_L', .05)), ('head turn of 1 degree', r*np.pi/180), ('head turn of 3 degrees (T16, end to end)', r*np.pi/60),
         ('smile, mouth 3 frames late: gap at the middle', S('Mouth_Smile02', .9)*(FB.EASE['in_out'](.5)-FB.EASE['in_out'](.5-3/24))), ('the whole big smile (Mouth_Smile02 .9)', S('Mouth_Smile02', .9)),
         ('Brow_Smily, whole', S('Brow_Smily_L', 1)), ('Eye_Lowereyelid, whole (.8)', S('Eye_Lowereyelid', .8)), ('Mouth_Doya02, whole (.8)', S('Mouth_Doya02', .8)), ('Brow_Up_L, whole (.8)', S('Brow_Up_L', .8))]
sizes = (15, 32, 71, 200, 600)
print(f"   {'pixels moved when a face is this many pixels high:':50s} {'mm':>5s} "+' '.join(f'{s:>6d}' for s in sizes))
for n, mm in items: print(f'   {n:50s} {mm:5.1f} '+' '.join(f'{mm*s/h:6.2f}' for s in sizes))
kw = dict(W=190, H=190, dist=0.72, side=0.12, height=0.05, look=0.06, fov=22)
fr = [0, 2, 4, 6, 8, 12, 16, 20, 26, 32]
cells = []
for n in ('smile', 'surprise', 'anger', 'smug'):
    b = nb(beats[n])
    cells += [(f'{n} TODAY {x}', f.draw(FB.today(mix[n], x), **kw)) for x in fr]
    for x in fr:
        w, g, hd = FB.sample(b, x); cells.append((f'{n} H01 {x}', f.draw(w, head=hd, gaze=g, **kw)))
sheet(cells, len(fr), f'{out}/strip_start.png')
cells = []
for n, fr2 in (('pain', [0, 7, 14, 20, 26, 32, 38, 44, 50, 56]), ('effort', [0, 3, 6, 9, 24, 39, 43, 46, 50, 54]), ('relief', [0, 6, 12, 24, 32, 38, 46, 58, 80, 120])):
    for x in fr2:
        w, g, hd = FB.sample(beats[n], x); cells.append((f'{n} H01 {x}', f.draw(w, head=hd, gaze=g, **kw)))
sheet(cells, 10, f'{out}/strip_rest.png')
# straight from smug to surprise, or through a blink
cells = []
for x in (0, 2, 3, 4, 5, 6, 8, 10, 12): cells.append((f'straight {x}', f.draw(FB.sample(nb(beats['surprise']), x, mix['smug'])[0], **kw)))
two = dict(nb(beats['anger']))
for x in (0, 4, 8, 10, 12, 14, 16, 20, 24): cells.append((f'smile>anger {x}', f.draw(FB.sample(two, x, mix['smile'])[0], **kw)))
two = dict(two, blink_at=[5])
for x in (0, 4, 8, 10, 12, 14, 16, 20, 24): cells.append((f'with a blink {x}', f.draw(FB.sample(two, x, mix['smile'])[0], **kw)))
sheet(cells, 9, f'{out}/strip_blink.png')
