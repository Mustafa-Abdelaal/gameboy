"""D04 M8: does the knee point the way the foot points? For planted feet (toe joint within 3 cm of the
floor) in every clip of four Star Rail heroes: the angle, seen from above, between the way the knee points
(knee bend direction) and the way the foot points (ankle to toe), and the same against the hips' facing.
Only frames with the knee bent over 15 degrees and the foot turned over 15 degrees from the hips count.
Run from the repository root: python3 -I docs/research/animation/results/D04-scripts/knee_dir.py"""
import os, sys
import numpy as np
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(here, '..', 'C04-scripts', 'lib'))
from fk import Char, qrot

def ang(a, b):
    a = a[[0, 2]]; b = b[[0, 2]]
    if np.linalg.norm(a) < 1e-6 or np.linalg.norm(b) < 1e-6: return None
    return np.degrees(np.arccos(np.clip(a @ b / np.linalg.norm(a) / np.linalg.norm(b), -1, 1)))

def main():
    kf, kh = [], []
    for cid in ['welt', 'saber', 'mydei', 'phainon']:
        c = Char(cid)
        hips_fwd0 = np.array([0, 0, 1.0])
        for nm in sorted(c.lib[2][-1][2]['_data'].keys()):
            fr = c.sample(nm)
            floor = min(min(P['LeftToes'][1], P['RightToes'][1]) for P, _, _ in fr)
            for P, G, _ in fr[::2]:
                hf = qrot(G['Hips'], qrot(np.array([-c.rg['Hips'][0], -c.rg['Hips'][1], -c.rg['Hips'][2], c.rg['Hips'][3]]), hips_fwd0))
                for S in ('Left', 'Right'):
                    H, K, A, T = P[S + 'UpperLeg'], P[S + 'LowerLeg'], P[S + 'Foot'], P[S + 'Toes']
                    if T[1] - floor > 0.03: continue
                    u = (A - H) / np.linalg.norm(A - H)
                    kd = (K - H) - u * ((K - H) @ u)
                    bend = 180 - np.degrees(np.arccos(np.clip(((H - K) @ (A - K)) / np.linalg.norm(H - K) / np.linalg.norm(A - K), -1, 1)))
                    fd = T - A
                    turn = ang(fd, hf)
                    if bend < 15 or turn is None or turn < 15: continue
                    a1, a2 = ang(kd, fd), ang(kd, hf)
                    if a1 is not None and a2 is not None:
                        kf.append(a1); kh.append(a2)
    kf, kh = np.array(kf), np.array(kh)
    print(f'{len(kf)} planted, bent, turned-out foot-frames (every 2nd frame)')
    print(f'knee vs foot direction: median {np.median(kf):.0f} deg (25-75 %: {np.percentile(kf,25):.0f}-{np.percentile(kf,75):.0f})')
    print(f'knee vs hips facing:    median {np.median(kh):.0f} deg (25-75 %: {np.percentile(kh,25):.0f}-{np.percentile(kh,75):.0f})')
    print(f'knee nearer the foot direction than the hips facing on {100*np.mean(kf < kh):.0f} % of them')

if __name__ == '__main__':
    main()
