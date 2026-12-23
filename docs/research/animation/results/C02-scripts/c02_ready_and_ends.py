"""C02: (1) how far each skill's own ready pose is from the idle and from the basic's ready pose;
(2) how far the first and last frame of basic, skill and return clips are from the idle's first frame.
Usage: GAMEBOY_REPO=<repo> python3 -I c02_ready_and_ends.py"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fk
from c02_measure import MAIN
READY = [('welt', ['Ani_StandBy', 'Ani_Skill01_Ready_Loop', 'Ani_Skill02_Ready_Loop']),
         ('phainon', ['Ani_StandBy', 'Ani_Skill01_Ready_Loop', 'Ani_Skill02_Ready_Loop']),
         ('gilgamesh', ['Ani_StandBy', 'Ani_Skill02_Ready_Loop'])]
print('(1) ready poses: mean and largest bone difference, hips height change, hand travel')
for cid, clips in READY:
    ch = fk.Char(cid); poses = {}
    for c in clips:
        rot, pos, n = ch.sample(c)
        G, P = ch.fk(rot, pos, n, [b for b in MAIN if b in ch.parent]); poses[c] = (rot, P)
    for i, c in enumerate(clips[1:], 1):
        for ref in clips[:i]:
            d = sorted(((b, fk.qangle(poses[ref][0][b][0], poses[c][0][b][0])) for b in MAIN if b in poses[c][0] and b in poses[ref][0]), key=lambda x: -x[1])
            hy = (poses[c][1]['Hips'][0, 1] - poses[ref][1]['Hips'][0, 1]) * 100
            rh = np.linalg.norm(poses[c][1]['RightHand'][0] - poses[ref][1]['RightHand'][0]) * 100
            lh = np.linalg.norm(poses[c][1]['LeftHand'][0] - poses[ref][1]['LeftHand'][0]) * 100
            print(f"  {cid} {c[4:]} vs {ref[4:]}: mean {np.mean([x[1] for x in d]):.1f} deg, top {[(b, round(a)) for b, a in d[:3]]}, hips {hy:+.1f} cm, right hand {rh:.0f} cm, left hand {lh:.0f} cm")
print('(2) largest main-bone difference from the idle first frame, at the clip start and end')
for cid in ['welt', 'archer', 'saber', 'mydei', 'phainon', 'gilgamesh']:
    ch = fk.Char(cid); idle, _, _ = ch.sample('Ani_StandBy'); out = []
    for c in ['Ani_Skill01', 'Ani_Skill02', 'Ani_Skill02_End', 'Ani_Skill02toStandby', 'Ani_Skill02toSkill01']:
        if c not in ch.clips: continue
        r, _, n = ch.sample(c)
        s = max(fk.qangle(idle[b][0], r[b][0]) for b in MAIN if b in r and b in idle)
        e = max(fk.qangle(idle[b][0], r[b][-1]) for b in MAIN if b in r and b in idle)
        out.append(f'{c[4:]} start {s:.0f}, end {e:.0f}')
    print(f'  {cid}: ' + '; '.join(out))
