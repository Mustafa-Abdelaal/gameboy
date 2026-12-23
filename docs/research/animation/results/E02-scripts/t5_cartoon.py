"""T5: Wang et al.'s cartoon animation filter (x* = x - A * Gaussian-smoothed second difference) on the
slash template's channels, all parts, and on a light hit. What it adds before the move (anticipation),
after (follow-through), and what it does to the contact frame and hand speed."""
import sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import polish as P, recipe
TPL = os.environ.get('GAMEBOY_REPO', '/home/claude/gameboy') + '/.claude/skills/animate-moves/templates/'
rig = recipe.Rig('saber')
def pre_post(x, y, ic):
    """per channel axis with the biggest move: how far y goes the opposite way before the move starts
    (anticipation, deg) and past the final value after the move (follow-through), and peak shift."""
    k = int(np.argmax(np.abs(x[-1] - x[0]) + np.abs(np.ptp(x, 0))))
    xa, ya = x[:, k], y[:, k]
    return xa, ya
for name in ['slash', 'hit_light']:
    r = json.load(open(TPL + name + '.json'))
    d, n = P.eval_dense(r)
    base = None
    for sigma, A in [(0, 0), (3, 2), (3, 4), (5, 4), (5, 8), (8, 8)]:
        dd = d if A == 0 else P.apply(d, P.cartoon_filter, sigma=sigma, A=A)
        Pp, G = P.solve_dense(rig, dd, n)
        m = P.metrics(rig, Pp, G, n, f'{name} sigma {sigma} A {A}', tip=(name == 'slash'))
        # anticipation added to the upper arm before its wind-up and the hips: deg beyond the raw range
        rows = []
        for ch in ['Hips', 'Chest', 'Head', 'R_UpperArm', 'R_LowerArm']:
            x, y = d[ch], dd[ch]
            lo, hi = x.min(0), x.max(0)
            beyond = np.maximum(y - hi, 0) + np.maximum(lo - y, 0)
            rows.append(f"{ch} {beyond.max():.1f}")
        # first frame the channel leaves its start value by > 0.5 deg (raw vs filtered): early start = pre-move
        ua = d['R_UpperArm']; uf = dd['R_UpperArm']
        s_raw = int(np.argmax(np.abs(ua - ua[0]).max(1) > 0.5)); s_f = int(np.argmax(np.abs(uf - uf[0]).max(1) > 0.5))
        print(f"{name:9} sigma {sigma} A {A}: hand peak {m['peak']:.1f} m/s at f{m['f0']}, fast part {m['burst']} f, jump {m['jump']:.2f} m"
              + (f", tip spike {m['arc_tip']['fast_spike']:.0f}" if name == 'slash' else '')
              + f" | most beyond the recipe's own range (deg): {', '.join(rows)} | upper arm starts moving at f{s_f} (raw f{s_raw})")
