"""D04 M1: leg and foot geometry of every character rig, in recipe units.

Run from the repository root:  python3 -I docs/research/animation/results/D04-scripts/rigs.py
For each rig (rest pose, skeleton space, read from the .glb):
  stretch   hip joint to ankle distance / (thigh + shin): 1.000 = fully straight leg
  knee      knee bend in degrees at rest (0 = straight)
  scale     pose_lib's pos_scale = Hips height / 1.1454 (recipe metres are multiplied by it)
  y98..y90  Hips_pos y (recipe metres) that brings the stretch to 98 %, 95 %, 90 % with feet at FootPos 0
  stance    stretch with stance_relaxed's Hips_pos y = -0.012
  a, f, h   ankle height above the floor, ankle-to-toe-joint forward distance, ankle-to-heel back distance
            (floor and heel from the vertices the foot and toes carry), all in recipe metres.
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glbrig import Rig, find_glb, CHARS

REF = 1.1454

def leg(rig, s):
    H, K, A = rig.pos[s + 'UpperLeg'], rig.pos[s + 'LowerLeg'], rig.pos[s + 'Foot']
    l1, l2 = np.linalg.norm(K - H), np.linalg.norm(A - K)
    d = np.linalg.norm(A - H)
    knee = 180 - np.degrees(np.arccos(np.clip(((H - K) @ (A - K)) / (l1 * l2), -1, 1)))
    return H, K, A, l1, l2, d, knee

def stretch_with_drop(H, A, L, dy):
    return np.linalg.norm(A - (H + np.array([0, dy, 0]))) / L

def drop_for(H, A, L, target):
    lo, hi = -L, 0.0
    for _ in range(60):
        mid = (lo + hi) / 2
        if stretch_with_drop(H, A, L, mid) > target: hi = mid
        else: lo = mid
    return (lo + hi) / 2

def main():
    rows = []
    for cid in sorted(os.listdir(CHARS)):
        if not os.path.isdir(os.path.join(CHARS, cid)):
            continue
        g = find_glb(cid)
        if not g:
            continue
        try:
            rig = Rig(g)
        except Exception as e:
            print(f'{cid}: cannot read ({e})'); continue
        if not rig.has('Hips', 'LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot'):
            print(f'{cid}: no humanoid legs in {os.path.basename(g)}'); continue
        sc = rig.pos['Hips'][1] / REF
        out = {'id': cid, 'scale': sc}
        H, K, A, l1, l2, d, knee = leg(rig, 'Left')
        L = l1 + l2
        out.update(stretch=d / L, knee=knee, thigh=l1, shin=l2, L=L)
        for t in (0.98, 0.95, 0.90):
            out[f'y{int(t*100)}'] = drop_for(H, A, L, t) / sc
        out['stance'] = stretch_with_drop(H, A, L, -0.012 * sc)
        pts = rig.carried_points(['LeftFoot', 'LeftToes'])
        if len(pts):
            floor = pts[:, 1].min()
            out['a'] = (A[1] - floor) / sc
            out['heel'] = (A[2] - pts[:, 2].min()) / sc
            out['tip'] = (pts[:, 2].max() - A[2]) / sc
        if 'LeftToes' in rig.pos:
            T = rig.pos['LeftToes']
            out['f'] = (T[2] - A[2]) / sc
            out['toe_h'] = (T[1] - (pts[:, 1].min() if len(pts) else 0)) / sc
        rows.append(out)
    cols = ['id', 'scale', 'stretch', 'knee', 'stance', 'y98', 'y95', 'y90', 'a', 'f', 'toe_h', 'heel', 'tip']
    print(' '.join(f'{c:>9s}' for c in cols))
    for r in rows:
        print(' '.join(f'{r[c]:>9.4f}' if isinstance(r.get(c), float) else f'{str(r.get(c, "-")):>9s}' for c in cols))
    ok = [r for r in rows if 0.8 < r['stretch'] <= 1.0]
    if ok:
        print('\nmedian over %d rigs:' % len(ok), ' '.join(f'{c} {np.median([r[c] for r in ok if c in r]):.4f}' for c in cols[1:] if all(c in r for r in ok)))

if __name__ == '__main__':
    main()
