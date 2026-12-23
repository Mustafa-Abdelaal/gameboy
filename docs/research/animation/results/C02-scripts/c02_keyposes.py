"""C02: break a clip into key poses (moments where the body slows to a stop) and strikes (speed peaks).
Usage: GAMEBOY_REPO=<repo> python3 -I c02_keyposes.py <character> <clip> [<clip> ...]"""
import sys, os, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fk
from c02_measure import MAIN, EFF, heading, unwrap_deg

cid = sys.argv[1]
ch = fk.Char(cid)
for clip in sys.argv[2:]:
    rot, pos, n = ch.sample(clip)
    need = [b for b in MAIN if b in ch.parent]
    G, P = ch.fk(rot, pos, n, need)
    act = np.zeros(n)
    for b in need:
        if b in rot:
            q = rot[b]
            act += np.array([0.0] + [fk.qangle(q[i - 1], q[i]) for i in range(1, n)])
    sm = np.convolve(act, np.ones(5) / 5, mode='same')
    hips = P['Hips']; y0 = hips[0, 1]; head0 = P['Head'][0, 1]
    face0 = heading(P['LeftUpperLeg'][0], P['RightUpperLeg'][0]) + 90.0  # facing direction from above
    f = np.array([math.sin(math.radians(face0)), 0, math.cos(math.radians(face0))])
    hh = unwrap_deg(heading(P['LeftUpperLeg'], P['RightUpperLeg'])); hh -= hh[0]
    cc = unwrap_deg(heading(P['LeftUpperArm'], P['RightUpperArm'])); cc -= cc[0]
    es = {e: np.r_[0.0, np.linalg.norm(np.diff(P[e], axis=0), axis=1) * 60.0] for e in EFF}
    fast = np.max(np.array(list(es.values())), axis=0)
    marks = []
    W = 6
    for i in range(n):
        lo, hi = max(0, i - W), min(n, i + W + 1)
        if i in (0, n - 1) or (sm[i] == sm[lo:hi].min() and sm[i] < 0.6 * sm.max()):
            marks.append((i, 'pose'))
        if fast[i] >= max(4.0, 0.35 * fast.max()) and fast[i] == fast[lo:hi].max():
            marks.append((i, 'STRIKE'))
    print(f'== {cid} {clip}: {n-1} frames, peak hand/foot {fast.max():.1f} m/s')
    print(' frame  kind    body°/f  hipsY_cm  hipsFwd_cm  hipsTurn°  chestTurn°  R_hand_up_cm R_hand_fwd_cm  L_hand_up_cm L_hand_fwd_cm  fastest')
    last = -99
    for i, k in sorted(marks):
        if k == 'pose' and i - last < 4: continue
        last = i
        d = hips[i] - hips[0]
        def hand(e):
            v = P[e][i] - hips[i]
            return (P[e][i, 1] - head0) * 100, float(np.dot(v, f)) * 100
        ru, rf = hand('RightHand'); lu, lf = hand('LeftHand')
        fe = max(es, key=lambda e: es[e][i])
        print(f' {i:5d}  {k:6s}  {act[i]:7.1f}  {d[1]*100:8.1f}  {np.dot(d,f)*100:10.1f}  {hh[i]:9.1f}  {cc[i]:10.1f}  {ru:12.1f} {rf:13.1f}  {lu:12.1f} {lf:13.1f}  {fe} {es[fe][i]:.1f}')
