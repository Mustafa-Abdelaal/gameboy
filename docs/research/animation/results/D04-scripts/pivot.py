"""D04 M7: when a Star Rail foot rises onto its toes, does the ball of the foot stay put?
For attack and hit clips of six heroes: frames where a foot is pitched toes-down more than 10 degrees past
its rest pitch while its toe joint is within 3 cm of the clip's floor; prints the toe joint's speed along the
floor there (median and 90th percentile, m/s) and the ankle's rise. Run from the repository root:
  python3 -I docs/research/animation/results/D04-scripts/pivot.py"""
import os, sys
import numpy as np
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(here, '..', 'C04-scripts', 'lib'))
from fk import Char

def main():
    allsp, allrise, allpitch = [], [], []
    for cid in ['welt', 'saber', 'mydei', 'phainon', 'archer', 'gilgamesh']:
        c = Char(cid)
        names = sorted(c.lib[2][-1][2]['_data'].keys())
        A0, T0 = c.restpos['LeftFoot'], c.restpos['LeftToes']
        v0 = T0 - A0; rest = np.degrees(np.arctan2(-v0[1], np.hypot(v0[0], v0[2])))
        sp, rise, pitch = [], [], []
        for nm in names:
            if not any(k in nm for k in ('Skill', 'Attack', 'Hit', 'Ultimate')):
                continue
            fr = c.sample(nm)
            floor = min(min(P['LeftToes'][1], P['RightToes'][1]) for P, _, _ in fr)
            for S in ('Left', 'Right'):
                for i in range(1, len(fr)):
                    P, Pp = fr[i][0], fr[i - 1][0]
                    T, A = P[S + 'Toes'], P[S + 'Foot']
                    v = T - A; p = np.degrees(np.arctan2(-v[1], np.hypot(v[0], v[2]))) - rest
                    if p > 10 and T[1] - floor < 0.03 and Pp[S + 'Toes'][1] - floor < 0.03:
                        d = T - Pp[S + 'Toes']; sp.append(np.hypot(d[0], d[2]) * 60); rise.append(A[1] - A0[1]); pitch.append(p)
        if sp:
            print(f'{cid:10s} {len(sp):5d} foot-frames on the toes: toe speed median {np.median(sp):.2f} m/s, 90% {np.percentile(sp, 90):.2f}; '
                  f'pitch median {np.median(pitch):.0f} deg; ankle up {100*np.median(rise):.1f} cm median')
        allsp += sp; allrise += rise; allpitch += pitch
    print(f'ALL        {len(allsp):5d} foot-frames: toe speed median {np.median(allsp):.2f} m/s (share under 0.2 m/s {100*np.mean(np.array(allsp) < 0.2):.0f} %), pitch median {np.median(allpitch):.0f} deg, ankle up {100*np.median(allrise):.1f} cm')

if __name__ == '__main__':
    main()
