"""D05 test T3: how the trail switch-on and switch-off frames change what the ribbon shows, on real
Star Rail strikes. Hand path stands in for the blade (the timing question only needs when slices
exist). Mirrors weapon_trail.gd: one slice per fighter frame, slices die after `lifetime`, and the
fighter's clock stops during hit-stop (no ageing, no new slices).
Usage: GAMEBOY_REPO=<repo> python3 -I trail_window.py"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fk
CASES = [('saber', 'Ani_Skill01', 'RightHand', 36), ('archer', 'Ani_Skill01', 'RightHand', 21), ('archer', 'Ani_Skill01', 'RightHand', 48),
         ('phainon', 'Ani_Skill01', 'RightHand', 23), ('phainon', 'Ani_Skill02', 'RightHand', 127), ('aml_minion02', 'Ani_Skill01', 'weapon_JNT', 44),
         ('aml_minion02', 'Ani_Skill01', 'weapon_JNT', 72)]
def burst(spd, hit):
    pk = hit - 6 + int(np.argmax(spd[hit - 6:hit + 2]))
    thr = 0.3 * spd[pk]; s = pk
    while s > 0 and spd[s - 1] > thr: s -= 1
    return s, pk
for cid, clip, bone, hit in CASES:
    c = fk.Char(cid); rot, pos, n = c.sample(clip); G, P = c.fk(rot, pos, n, [bone])
    p = P[bone]; seg = np.r_[0, np.linalg.norm(np.diff(p, axis=0), axis=1)]; spd = seg * 60
    s, pk = burst(spd, hit)
    fast = seg[s + 1:hit + 1].sum()
    print(f"\n{cid} {clip} hit {hit}: fast part starts {s} ({s-hit:+d}), peak {pk} ({pk-hit:+d}), path in fast part {fast:.2f} m")
    for life in (0.16, 0.25, 0.40):
        lf = life * 60
        row = []
        for on in (-12, -8, -6, -4, -2, 0):
            f_on = hit + on
            alive = [i for i in range(max(f_on, 1), hit + 1) if hit - i < lf]
            cover = sum(seg[i] for i in alive if i > s) / fast if fast else 0
            early = sum(seg[i] for i in range(max(f_on, 1), s + 1))  # path drawn before the fast part starts
            row.append(f"on {on:+d}: {cover*100:3.0f}% (wind-up {early*100:3.0f} cm)")
        print(f"  lifetime {life:.2f} s | " + ' | '.join(row))
