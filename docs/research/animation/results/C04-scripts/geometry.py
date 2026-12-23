"""C04 M1: how far and how fast the game slides a fighter to its target and back.
Reads battle_presentation.tres, every timeline and every effect style. Run from the repo root."""
import re, glob, math, itertools, os
def vec(s): return tuple(float(x) for x in s.split(','))
cfg = open('content/presentation/battle_presentation.tres').read()
def get(name):
    m = re.search(rf'^{name} = (.*)$', cfg, re.M); return m.group(1)
pc = vec(get('party_center')[8:-1]); ec = vec(get('enemy_center')[8:-1])
ps = vec(get('party_slot_spacing')[8:-1]); es = vec(get('enemy_slot_spacing')[8:-1])
frac = float(get('lunge_fraction')); ret = float(get('lunge_return_duration'))
sm = open('content/animation_map/motion_smoothing.tres').read()
ant_d = float(re.search(r'anticipation_distance = (.*)', sm).group(1)); ant_t = float(re.search(r'anticipation_time = (.*)', sm).group(1))
def slots(c, s, n): mid=(n-1)/2; return [tuple(c[i]+s[i]*(k-mid) for i in range(3)) for k in range(n)]
heroes = slots(pc, ps, 4); enemies = slots(ec, es, 3)
d = [math.dist((h[0],h[2]),(e[0],e[2])) for h in heroes for e in enemies]
print(f'hero->enemy home distance (4 heroes, 3 enemies): min {min(d):.2f} m, max {max(d):.2f} m, middle {sorted(d)[len(d)//2]:.2f} m')
print(f'default lunge_fraction {frac}: travel {min(d)*frac:.2f} to {max(d)*frac:.2f} m; gap left to target {min(d)*(1-frac):.2f} to {max(d)*(1-frac):.2f} m')
print(f'pull-back first: {ant_d*100:.0f}% of the dash distance over {ant_t*60:.0f} frames at 60/s')
print()
print(f"{'timeline':28} fps travel_start(frames before contact)  dash_s  dash_f60  return_beat_f60  speed m/s at frac .6 (min-max)")
rows=[]
for f in sorted(glob.glob('content/presentation/timelines/*.tres')):
    t = open(f).read(); m_=re.search(r'^fps = (\d+)', t, re.M); fps = int(m_.group(1)) if m_ else 30
    trav = re.findall(r'frame = (-?\d+)\nkind = &"travel"', t)
    rb = re.search(r'name = &"return"\nstart_frame = (\d+)\nend_frame = (\d+)', t)
    retf = (int(rb.group(2))-int(rb.group(1)))*60/fps if rb else None
    if not trav: rows.append((os.path.basename(f)[:-5], fps, None, None, retf)); continue
    fr = -int(trav[0]); secs = fr/fps
    rows.append((os.path.basename(f)[:-5], fps, fr, secs, retf))
for name,fps,fr,secs,retf in rows:
    if fr is None: print(f'{name:28} {fps:3}  no travel cue{"":21} return {retf}'); continue
    v1=min(d)*frac/secs; v2=max(d)*frac/secs
    print(f'{name:28} {fps:3}  {fr:3}{"":34} {secs:.3f}  {secs*60:5.1f}  {retf if retf is None else round(retf,1)!s:>8}   {v1:5.1f}-{v2:5.1f}')
print()
print('styles that change the dash length (lunge_fraction; -1 = use the default 0.6, 0 = no dash):')
for f in sorted(glob.glob('content/presentation/styles/*.tres')):
    m = re.search(r'lunge_fraction = (.*)', open(f).read())
    if m: print(f'  {os.path.basename(f)[:-5]:20} {m.group(1)}')
