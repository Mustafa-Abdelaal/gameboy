"""D05: per-frame body measures of one clip (60 fps) next to Star Rail's effect and damage times.
Usage: GAMEBOY_REPO=<repo> python3 -I body_vs_fx.py <char> <clip> <tbgd_d05.json> <row key> [bones,...]"""
import sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fk
cid, clip, js, key = sys.argv[1:5]
bones = sys.argv[5].split(',') if len(sys.argv) > 5 else ['RightHand', 'LeftHand', 'LeftFoot', 'RightFoot', 'Hips']
c = fk.Char(cid); rot, pos, n = c.sample(clip); G, P = c.fk(rot, pos, n, bones)
r = json.load(open(js))[key]
L = n - 1
marks = {}
for h in sorted(set(r['hits'])): marks.setdefault(int(round(h * L)), []).append('HIT')
for e in r['anim_fx']:
    if e['type'] == 'TriggerEffect':
        marks.setdefault(int(round(e['t'] * L)), []).append(e['cat'] + ':' + e['fx'].split('_00_')[-1][:20])
spd = {b: np.r_[0, np.linalg.norm(np.diff(P[b], axis=0), axis=1) * 60] for b in bones}
print(f"{cid} {clip} frames {n} (our copy; Star Rail's normalized time x {L})")
print('frame ' + ' '.join(f'{b[:9]:>9}spd' for b in bones) + ' ' + ' '.join(f'{b[:6]:>6}_y' for b in bones if 'Foot' in b or b == 'Hips') + '  events')
for i in range(n):
    show = (i in marks) or (i % int(os.environ.get("EVERY","6")) == 0)
    if not show: continue
    print(f'{i:5d} ' + ' '.join(f'{spd[b][i]:12.2f}' for b in bones) + ' ' + ' '.join(f'{P[b][i][1]:8.3f}' for b in bones if 'Foot' in b or b == 'Hips') + '  ' + ' '.join(marks.get(i, [])))
