"""D04 M6: does a planted foot stay put BETWEEN keys?

pose_lib.gd solves the leg (IK) only at the times it bakes. With ease words ("eased" recipes) it bakes
every 1/60 s, so the foot is exact on every frame. Without ease words (interp "cubic", the default; all
20 recipes in tools/anim/recipes) it bakes only at the key times, and Godot blends the thigh and shin
turns between them. A blend of two leg solutions does not keep the ankle on its mark, so the foot drifts.
This builds the leg at two keys, blends the turns at every frame in between (slerp of the thigh's
direction and of the knee angle: a close stand-in for Godot's rotation blend), and prints how far the
ankle leaves the spot it should keep. Run from the repository root:
  python3 -I docs/research/animation/results/D04-scripts/between_keys.py"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from legs import Body, euler

def solve(b, s, hips_pos, foot_pos):
    d = b.side[s]
    hip = b.hips0 + np.array(hips_pos) * b.sc + (d['H'] - b.hips0)
    tgt = d['A'] + np.array(foot_pos) * b.sc
    l1, l2 = d['l1'], d['l2']
    to = tgt - hip; dist = min(np.linalg.norm(to), (l1 + l2) * 0.9995); u = to / np.linalg.norm(to)
    a = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist); h = np.sqrt(max(l1 * l1 - a * a, 0))
    pole = np.array([0, 0, 1.0]); pole = pole - u * (u @ pole); pole /= np.linalg.norm(pole)
    knee = hip + u * a + pole * h
    return hip, (knee - hip) / l1, np.arccos(np.clip(((hip - knee) @ (tgt - knee)) / (l1 * np.linalg.norm(tgt - knee) + 1e-12), -1, 1)), tgt

def slerp(a, b, t):
    om = np.arccos(np.clip(a @ b, -1, 1))
    return a if om < 1e-9 else (np.sin((1 - t) * om) * a + np.sin(t * om) * b) / np.sin(om)

def drift(b, s, k0, k1, n):
    h0, t0, q0, g0 = solve(b, s, *k0); h1, t1, q1, g1 = solve(b, s, *k1)
    d = b.side[s]; l1, l2 = d['l1'], d['l2']
    # plane of the leg: shin direction = thigh direction turned toward the foot by (180 - inner angle)
    worst = 0
    for i in range(n + 1):
        t = i / n
        hip = h0 + (h1 - h0) * t
        th = slerp(t0, t1, t)
        inner = q0 + (q1 - q0) * t
        # side axis of the knee: from both keys' planes, blended
        ax0 = np.cross(t0, g0 - (h0 + t0 * l1)); ax1 = np.cross(t1, g1 - (h1 + t1 * l1))
        ax = ax0 / np.linalg.norm(ax0) * (1 - t) + ax1 / np.linalg.norm(ax1) * t; ax /= np.linalg.norm(ax)
        bend = np.pi - inner
        c, sn = np.cos(bend), np.sin(bend)
        shin = th * c + np.cross(ax, th) * sn + ax * (ax @ th) * (1 - c)
        ankle = hip + th * l1 + shin * l2
        want = g0 + (g1 - g0) * t
        worst = max(worst, np.linalg.norm(ankle - want))
    return worst

def main():
    cases = [
        ('crouch 0.10 m, feet still', ([0, -0.012, 0], [0.06, 0, 0.08]), ([0, -0.112, 0], [0.06, 0, 0.08])),
        ('lunge: hips down 0.14, forward 0.15', ([0, -0.012, 0], [0.1, 0, 0.2]), ([0, -0.15, 0.15], [0.1, 0, 0.2])),
        ('back leg of that lunge', ([0, -0.012, 0], [-0.04, 0, -0.16]), ([0, -0.15, 0.15], [-0.04, 0, -0.16])),
        ('weight shift sideways 0.08', ([0, -0.03, 0], [0.1, 0, 0]), ([0.08, -0.03, 0], [0.1, 0, 0])),
        ('deep squat 0.30', ([0, -0.012, 0], [0.1, 0, 0.05]), ([0, -0.312, 0.05], [0.1, 0, 0.05])),
        ('idle bob 0.008', ([0, -0.012, 0], [0.06, 0, 0.0]), ([0, -0.004, 0], [0.06, 0, 0.0])),
    ]
    for cid in ['welt', 'saber', 'sonic']:
        b = Body(cid)
        print(f'\n{cid}')
        for name, k0, k1 in cases:
            w = drift(b, 'L', k0, k1, 60)
            print(f'  {name:38s} ankle leaves its spot by up to {100*w:.1f} cm ({100*w/b.sc:.1f} recipe cm)')

if __name__ == '__main__':
    main()
