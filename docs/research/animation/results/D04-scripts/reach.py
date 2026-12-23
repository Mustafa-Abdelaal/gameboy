"""D04 M5: how high the hips may stand for a given foot placement before a leg goes straight.

For each rig: the highest Hips_pos y (recipe metres) that keeps BOTH legs at or under 98 % and 95 % of
their length, when one foot steps forward by z and the other back by z (and both out by x), with the
hips centred between the feet (Hips_pos z = 0). Also the leg length in recipe metres.
Run from the repository root: python3 -I docs/research/animation/results/D04-scripts/reach.py [--test]
--test checks the one-line formula of the report against the exact limit at 60 random placements on 7 bodies."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from legs import Body

def max_hips_y(b, feet, limit, hips_z=0.0, hips_x=0.0):
    lo, hi = -1.0, 0.3
    for _ in range(50):
        mid = (lo + hi) / 2
        ok = all(b.leg(s, [hips_x, mid, hips_z], [0, 0, 0], f, [0, 0, 0])['want'] <= limit for s, f in feet.items())
        lo, hi = (mid, hi) if ok else (lo, mid)
    return lo

def formula(d, x):
    """The rule the report gives: Hips_pos y <= -(0.02 + 0.8 d^2 + 0.5 x^2)."""
    return -(0.02 + 0.8 * d * d + 0.5 * x * x)

def test_formula(n=60, seed=1):
    import random
    random.seed(seed)
    print('formula minus the true 98 % limit at random placements (positive = the formula is lower, so safe):')
    for cid in ['welt', 'saber', 'gintoki', 'flame_reaver', 'alice', 'raiden_shogun', 'lasignora']:
        b = Body(cid); errs = []
        for _ in range(n):
            fz = random.uniform(0, 0.35); bz = -random.uniform(0, 0.35); fx = random.uniform(0, 0.15); bx = -random.uniform(0, 0.15)
            hz = random.uniform(-0.1, 0.2); hx = random.uniform(-0.05, 0.05)
            true = max_hips_y(b, {'L': [fx, 0, fz], 'R': [bx, 0, bz]}, 0.98, hz, hx)
            d = max(abs(fz - hz), abs(bz - hz)); x = max(abs(fx - hx), abs(bx - hx))
            errs.append(true - formula(d, x))
        errs = np.array(errs)
        print(f'  {cid:13s} min {errs.min():+.3f}  median {np.median(errs):+.3f}  max {errs.max():+.3f}')

def main():
    if '--test' in sys.argv:
        test_formula(); return
    for cid in ['welt', 'saber', 'gintoki', 'flame_reaver', 'sonic']:
        b = Body(cid)
        d = b.side['L']
        print(f'\n{cid}: leg {(d["l1"]+d["l2"])/b.sc:.3f} recipe m; hip joints {abs(b.side["L"]["H"][0]-b.side["R"]["H"][0])/b.sc:.3f} apart')
        print('  feet (front/back z, out x)   Hips_pos y max at 98 %   at 95 %   at 90 %')
        for z in (0.0, 0.1, 0.2, 0.3, 0.4, 0.5):
            for x in (0.0, 0.1, 0.2):
                feet = {'L': [x, 0, z], 'R': [-x, 0, -z]}
                vals = [max_hips_y(b, feet, lim) for lim in (0.98, 0.95, 0.90)]
                print(f'  z ±{z:.1f}  x ±{x:.1f}                 {vals[0]:+.3f}           {vals[1]:+.3f}    {vals[2]:+.3f}')

if __name__ == '__main__':
    main()
