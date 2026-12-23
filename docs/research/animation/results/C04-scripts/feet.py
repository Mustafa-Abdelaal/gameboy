"""C04 M3: feet and hips frame by frame in clips that travel. 60 frames a second.
Planted = foot within 4 cm of its lowest height in the clip. Slide = planted foot moving faster than 0.2 m/s (A01's limit)."""
import sys, os, math
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'lib'))
from fk import Char
CLIPS = [('aml_minion02','Ani_Appear'),('flame_reaver','Ani_Skill05_Pre'),('flame_reaver','Ani_Skill05_Attack'),
         ('saber','Ani_Skill01'),('saber','Ani_Skill02'),('welt','Ani_Skill01'),('mydei','Ani_Skill01'),('mydei','Ani_Skill03_Full'),
         ('phainon','Ani_Skill01'),('welt','Ani_Hit_H')]
if len(sys.argv) > 2: CLIPS = [(sys.argv[1], sys.argv[2])]
verbose = len(sys.argv) > 2
cache = {}
for cid, clip in CLIPS:
    c = cache.get(cid) or Char(cid); cache[cid] = c
    fr = c.sample(clip)
    feet = [b for b in ('LeftToes','RightToes') if b in c.parent] or ['LeftFoot','RightFoot']
    H = np.array([f[0]['Hips'] for f in fr]); n = len(fr)
    out = {}
    for b in feet:
        P = np.array([f[0][b] for f in fr]); y = P[:,1]; floor = y.min()
        sp = np.r_[0, np.hypot(np.diff(P[:,0]), np.diff(P[:,2]))*60]
        planted = y < floor + 0.04
        lifts = sum(1 for i in range(1,n) if planted[i-1] and not planted[i])
        slide = planted & (sp > 0.2)
        out[b] = (planted, sp, y-floor, lifts, slide)
    hs = np.r_[0, np.hypot(np.diff(H[:,0]), np.diff(H[:,2]))*60]
    both_air = ~(out[feet[0]][0] | out[feet[1]][0])
    travel = np.hypot(H[:,0]-H[0,0], H[:,2]-H[0,2])
    moving = np.where(hs > 0.5)[0]
    print(f'== {cid} {clip}: {n} frames, hips farthest {travel.max():.2f} m at frame {travel.argmax()}, peak hips floor speed {hs.max():.1f} m/s at {hs.argmax()}, hips rise {H[:,1].max()-H[0,1]:.2f} m')
    if len(moving): print(f'   hips faster than 0.5 m/s from frame {moving[0]} to {moving[-1]}; both feet off the floor {both_air.sum()} frames' + (f' ({np.where(both_air)[0][0]}-{np.where(both_air)[0][-1]})' if both_air.any() else ''))
    for b in feet:
        planted, sp, hy, lifts, slide = out[b]
        ps = sp[planted]
        print(f'   {b:9}: planted {planted.sum():3}/{n} frames, {lifts} lift-offs, highest lift {hy.max():.2f} m, sliding frames {slide.sum()} (planted speed median {np.median(ps) if len(ps) else 0:.2f}, max {ps.max() if len(ps) else 0:.2f} m/s)')
    if verbose:
        for i in range(0, n, 3):
            print(f'   f{i:3} hips {travel[i]:5.2f} m {hs[i]:5.2f} m/s  ' + '  '.join(f'{b[:5]} h{out[b][2][i]:.2f} v{out[b][1][i]:4.1f}{"P" if out[b][0][i] else " "}' for b in feet))
