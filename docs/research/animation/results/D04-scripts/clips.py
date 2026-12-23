"""D04 M2: legs and feet in the clips exported from Honkai: Star Rail (the imported libraries).

For every clip of every character that has a <id>_reset.res and <id>_imported.res, at 60 fps:
  stretch    hip joint to ankle / (thigh + shin)       (1.000 = straight leg)
  knee pops  frames where the leg is over 98.5 % straight and the knee turns over 5 degrees in one frame
  heel lift  how far the foot pitches toes-down from its rest pitch while the toe joint stays near the floor
  hips       the Hips bone's height change from the rest pose, in leg lengths
Uses the forward-kinematics reader from C04 (C04-scripts/lib/fk.py).
Run from the repository root: python3 -I docs/research/animation/results/D04-scripts/clips.py [--json out.json]"""
import os, sys, json, argparse
import numpy as np
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(here, '..', 'C04-scripts', 'lib'))
from fk import Char, qrot

ROOT = os.path.abspath(os.path.join(here, *(['..'] * 5)))

def category(name):
    n = name.lower()
    if 'standby' in n or 'ready_loop' in n or n.endswith('idle') or 'idle' in n: return 'idle'
    if 'die' in n or 'defeat' in n or 'death' in n: return 'defeat'
    if 'hit' in n: return 'hit'
    if 'stun' in n: return 'stun'
    if 'skill' in n or 'attack' in n or 'ultimate' in n: return 'attack'
    return 'other'

def legs_of(c):
    out = {}
    for S in ('Left', 'Right'):
        H, K, A = (c.restpos[S + b] for b in ('UpperLeg', 'LowerLeg', 'Foot'))
        out[S] = (np.linalg.norm(K - H), np.linalg.norm(A - K))
    return out

def measure(cid):
    c = Char(cid)
    L = legs_of(c)
    _, _, res = c.lib
    names = sorted(res[-1][2]['_data'].keys())
    up = np.array([0, 1.0, 0])
    rest_hips = None
    rows = []
    for nm in names:
        try:
            fr = c.sample(nm)
        except Exception as e:
            continue
        if rest_hips is None:
            pass
        st, pops, lifts, hips, knees = [], 0, [], [], []
        floor = min(min(P['LeftToes'][1], P['RightToes'][1]) for P, _, _ in fr) if 'LeftToes' in fr[0][0] else None
        prevk = {}
        for P, G, _ in fr:
            for S in ('Left', 'Right'):
                l1, l2 = L[S]
                H, K, A = P[S + 'UpperLeg'], P[S + 'LowerLeg'], P[S + 'Foot']
                s = np.linalg.norm(A - H) / (l1 + l2)
                k = 180 - np.degrees(np.arccos(np.clip(((H - K) @ (A - K)) / (np.linalg.norm(H - K) * np.linalg.norm(A - K)), -1, 1)))
                st.append(s); knees.append(k)
                if S in prevk and max(s, prevk[S][0]) > 0.985 and abs(k - prevk[S][1]) > 5:
                    pops += 1
                prevk[S] = (s, k)
                if S + 'Toes' in P and floor is not None:
                    T = P[S + 'Toes']
                    v = T - A
                    pitch = np.degrees(np.arctan2(-v[1], np.hypot(v[0], v[2])))   # toes below ankle = positive
                    if T[1] - floor < 0.03:
                        lifts.append(pitch)
            hips.append(P['Hips'][1])
        lens = np.mean([sum(L[S]) for S in L])
        rest_pitch = None
        T0, A0 = c.restpos.get('LeftToes'), c.restpos['LeftFoot']
        if T0 is not None:
            v0 = T0 - A0; rest_pitch = np.degrees(np.arctan2(-v0[1], np.hypot(v0[0], v0[2])))
        st = np.array(st)
        rows.append(dict(char=cid, clip=nm, cat=category(nm), frames=len(fr),
                         med=float(np.median(st)), p95=float(np.percentile(st, 95)), max=float(st.max()),
                         over98=float((st > 0.98).mean()), over995=float((st > 0.995).mean()), pops=pops,
                         knee_med=float(np.median(knees)),
                         heel_lift=float(max(lifts) - rest_pitch) if lifts and rest_pitch is not None else None,
                         hips_range=float((max(hips) - min(hips)) / lens), hips_min=float((min(hips) - c.restpos['Hips'][1]) / lens),
                         hips_max=float((max(hips) - c.restpos['Hips'][1]) / lens)))
    return rows

def main():
    ap = argparse.ArgumentParser(); ap.add_argument('--json')
    a = ap.parse_args()
    chars = sorted(d for d in os.listdir(os.path.join(ROOT, 'assets', 'characters'))
                   if os.path.exists(os.path.join(ROOT, 'assets', 'characters', d, f'{d}_reset.res')))
    rows = []
    for cid in chars:
        try:
            rows += measure(cid)
        except Exception as e:
            print(f'{cid}: skipped ({type(e).__name__}: {e})')
    if a.json:
        json.dump(rows, open(a.json, 'w'), indent=1)
    print(f'{len(rows)} clips from {len(set(r["char"] for r in rows))} characters: {", ".join(sorted(set(r["char"] for r in rows)))}')
    print(f'{"category":8s} {"clips":>5s} {"median stretch":>14s} {"p95":>6s} {"frames>98%":>10s} {"frames>99.5%":>12s} {"clips w/ pops":>13s} {"knee med":>8s} {"heel lift med/max":>17s} {"hips low med":>12s}')
    for cat in ('idle', 'attack', 'hit', 'stun', 'defeat', 'other'):
        R = [r for r in rows if r['cat'] == cat]
        if not R: continue
        hl = [r['heel_lift'] for r in R if r['heel_lift'] is not None]
        print(f'{cat:8s} {len(R):5d} {np.median([r["med"] for r in R])*100:13.1f}% {np.median([r["p95"] for r in R])*100:5.1f}% '
              f'{np.mean([r["over98"] for r in R])*100:9.0f}% {np.mean([r["over995"] for r in R])*100:11.0f}% {sum(r["pops"] > 0 for r in R):13d} '
              f'{np.median([r["knee_med"] for r in R]):8.1f} {np.median(hl) if hl else float("nan"):8.1f}/{max(hl) if hl else float("nan"):<8.1f} {np.median([r["hips_min"] for r in R]):12.3f}')

if __name__ == '__main__':
    main()
