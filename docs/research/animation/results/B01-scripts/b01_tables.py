"""Reproduce the B01 tables from the repo's imported Star Rail clips.
Run from the repo root:  python3 -I docs/research/animation/results/B01-scripts/b01_tables.py
Reads assets/characters/<id>/<id>_imported.res (Godot binary resources) as data only."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import godot_res as g, measure as m
HEROES = ['welt', 'archer', 'saber', 'mydei', 'phainon', 'gilgamesh']
ALL = HEROES + ['flame_reaver', 'aml_minion02', 'aml_minion03']
CHAINS = {'R arm': ['RightUpperArm', 'RightLowerArm', 'RightHand'], 'L arm': ['LeftUpperArm', 'LeftLowerArm', 'LeftHand'],
          'R leg': ['RightUpperLeg', 'RightLowerLeg', 'RightFoot'], 'L leg': ['LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot']}
def lib(c): return g.animations(f'assets/characters/{c}/{c}_imported.res')
def pose(b, i): return {x: b[x][1][i] for x in m.MAIN}
def diff(p, q): return max(m.ang(p[x], q[x]) for x in p)
def main_speeds(b): return {x: m.speeds(b[x][1]) for x in m.MAIN}

print('# T1 idle (Ani_StandBy)')
for c in HEROES:
    b, hp = m.load_clip(lib(c)['Ani_StandBy']); rng = lambda x: max(m.ang(b[x][1][0], q) for q in b[x][1])
    sp = main_speeds(b); sec = [x for x in b if m.classify(x) in ('hair', 'cloth')]
    ys = [p[1] for p in hp[1]]
    print(c, 'frames', len(ys) - 1, 'upperchest', round(rng('UpperChest'), 1), 'chest', round(rng('Chest'), 1), 'head', round(rng('Head'), 1),
          'upperarm', round(max(rng('LeftUpperArm'), rng('RightUpperArm')), 1), 'max deg/frame', round(max(max(v) for v in sp.values()), 2),
          'seam', round(diff(pose(b, 0), pose(b, -1)), 3), 'secondary moving >5deg', sum(1 for x in sec if rng(x) > 5), '/', len(sec),
          'hips up-down cm', round(100 * (max(ys) - min(ys)), 2))

print('\n# T2 strike shape (fastest 3-bone chain): rise 25%->peak, fall peak->25%, peak->10% (frames)')
for c in HEROES:
    L = lib(c)
    for clip in ['Ani_Skill01', 'Ani_Skill02']:
        b, _ = m.load_clip(L[clip]); N = len(b['Hips'][1]); sp = {x: m.speeds(b[x][1]) for x in b}
        best = None
        for k, ch in CHAINS.items():
            s = [sum(sp[x][i] for x in ch) for i in range(N)]; pk = max(range(N), key=lambda i: s[i])
            if not best or s[pk] > best[2]: best = (k, pk, s[pk], s)
        k, pk, pv, s = best
        i = pk
        while i > 0 and s[i] > 0.25 * pv: i -= 1
        j = pk
        while j < N - 1 and s[j] > 0.25 * pv: j += 1
        j2 = pk
        while j2 < N - 1 and s[j2] > 0.10 * pv: j2 += 1
        print(c, clip, 'frames', N - 1, k, 'peak frame', pk, 'deg/frame', round(pv), 'rise', pk - i, 'fall', j - pk, 'to10%', j2 - pk)

print('\n# T3 start and end poses against idle frame 0 (largest bone difference, degrees)')
for c in HEROES:
    L = {k: m.load_clip(v)[0] for k, v in lib(c).items()}; sb = pose(L['Ani_StandBy'], 0)
    rl = [k for k in L if k.endswith('Skill01_Ready_Loop')]
    out = [c]
    for k in ['Ani_Skill01', 'Ani_Skill02', 'Ani_Hit_L', 'Ani_Hit_H', 'Ani_Revive', 'Ani_State_Stun_Recover']:
        out.append(f"{k[4:]} end={diff(pose(L[k], -1), sb):.0f}")
    if rl: out.append(f"Skill01 start vs ready loop={diff(pose(L['Ani_Skill01'], 0), pose(L[rl[0]], 0)):.0f}")
    print(' | '.join(out))

print('\n# T4 reactions: body speed (sum of 20 bones, deg/frame) on frames 1-3, peak frame, last moving frame, still frames at end')
for c in HEROES:
    L = lib(c)
    for clip in ['Ani_Hit_L', 'Ani_Hit_H', 'Ani_State_Stun', 'Ani_Die', 'Ani_Revive']:
        b, _ = m.load_clip(L[clip]); N = len(b['Hips'][1]); sp = main_speeds(b)
        A = [sum(sp[x][i] for x in sp) for i in range(N)]; M = [max(sp[x][i] for x in sp) for i in range(N)]
        last = max([i for i in range(N) if M[i] >= 1.0] or [0])
        print(c, clip, 'frames', N - 1, 'f1-3', [round(a) for a in A[1:4]], 'peak', max(range(N), key=lambda i: A[i]), 'last moving', last, 'still at end', N - 1 - last)

print('\n# T5 frozen frames (every main bone < 0.02 deg/frame) and one-frame whole-body jumps (> 60 deg summed, > 2.5x both neighbours)')
for c in ALL:
    for clip, p in lib(c).items():
        b, _ = m.load_clip(p); N = len(b['Hips'][1]); sp = main_speeds(b)
        M = [max(sp[x][i] for x in sp) for i in range(N)]; A = [sum(sp[x][i] for x in sp) for i in range(N)]
        frozen = sum(1 for i in range(1, N) if M[i] < 0.02)
        jumps = [i for i in range(2, N - 1) if A[i] > 60 and A[i] > 2.5 * max(A[i - 1], A[i + 1])]
        if frozen or jumps: print(c, clip, 'frozen frames', frozen, 'jumps at', jumps)
