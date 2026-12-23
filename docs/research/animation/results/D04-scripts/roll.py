"""D04 M3: foot roll in a recipe. Turning L_Foot / R_Foot turns the foot about the ANKLE, so the toes
or the heel dig into the floor unless FootPos moves the ankle too. This prints, for each rig, the
FootPos (recipe metres) that keeps the ball of the foot (the toe joint) still for a heel lift of
theta degrees (Foot x = +theta, toes down), and keeps the back of the heel still for a toe lift
(Foot x = -theta, heel strike), then checks the result by building the leg (legs.py).

Formula (verified here by the build): FootPos = (v - Rx(theta) v) / scale, where v goes from the pivot
to the ankle at rest and scale is pose_lib's pos_scale.
Run from the repository root: python3 -I docs/research/animation/results/D04-scripts/roll.py
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from legs import Body, rx

STANCE = [0.0, -0.012, 0.0]

def pivots(b, s='L'):
    d = b.side[s]
    pts = np.vstack([x for x in (d['foot'], d['toes']) if len(x)])
    heel = pts[pts[:, 2] <= pts[:, 2].min() + 0.01]
    heel = heel[heel[:, 1].argmin()]
    ball = d['T'].copy() if d['T'] is not None else None
    if ball is not None:
        ball[1] = b.floor     # the ball of the foot rests on the floor under the toe joint
    return heel, ball

def offset(b, pivot, theta, s='L'):
    A = b.side[s]['A']
    v = A - pivot
    return (pivot + rx(theta) @ v - A) / b.sc

def main():
    thetas = [10, 20, 30, 45]
    for cid in ['welt', 'saber', 'gintoki', 'flame_reaver', 'sonic']:
        b = Body(cid)
        heel, ball = pivots(b)
        A = b.side['L']['A']
        print(f'\n{cid}: ankle {100*(A[1]-b.floor)/b.sc:.1f} cm up, ball {100*(ball[2]-A[2])/b.sc:.1f} cm ahead, heel {100*(A[2]-heel[2])/b.sc:.1f} cm behind (recipe cm)')
        for th in thetas:
            o = offset(b, ball, th)
            # build it: heel lift with toes kept flat (Toes x = -theta)
            r = b.leg('L', STANCE, [0, 0, 0], o, [th, 0, 0], [-th, 0, 0])
            r0 = b.leg('L', STANCE, [0, 0, 0], [0, 0, 0], [th, 0, 0], [0, 0, 0])
            o2 = offset(b, heel, -th)
            r2 = b.leg('L', STANCE, [0, 0, 0], o2, [-th, 0, 0], [0, 0, 0])
            r20 = b.leg('L', STANCE, [0, 0, 0], [0, 0, 0], [-th, 0, 0], [0, 0, 0])
            print(f'  heel lift {th:2d} deg: FootPos y {o[1]:+.3f} z {o[2]:+.3f}  (without it: lowest point {100*r0["low"]:+.1f} cm; with it {100*r["low"]:+.1f} cm)'
                  f'  | toe lift {th:2d} deg: FootPos y {o2[1]:+.3f} z {o2[2]:+.3f}  (without {100*r20["low"]:+.1f} cm; with {100*r2["low"]:+.1f} cm)')

if __name__ == '__main__':
    main()
