"""D04 worked example: the slash template with its feet and legs redone by the D04 rules.

The upper body is copied from .claude/skills/animate-moves/templates/slash.json unchanged. Only Hips_pos,
L_FootPos, R_FootPos, L_Foot, R_Foot, L_Toes and R_Toes are rewritten:
  - every foot that changes place is lifted 0.04 m halfway (one foot at a time) instead of dragged, and its
    first 3 frames go mostly up (1.2 cm up, under 1 cm along) so it does not scrape as it leaves;
  - the front foot lands heel first (toes up 10 degrees) on the contact frame and rolls flat 4 frames later;
  - the back foot rises onto its ball (heel up 20 degrees) while the hips drive forward, with FootPos moved
    by the foot-roll formula so the ball stays on its spot (roll.py), and comes down before it steps home;
  - the hips never ask a leg for more than 98 % of its length (reach.py), and nothing uses "over" on Hips_pos.
Writes D04-example/D04_SlashFeet.json. Run from the repository root:
  python3 -I docs/research/animation/results/D04-scripts/make_example.py"""
import os, sys, json
import numpy as np
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
root = os.path.abspath(os.path.join(here, *(['..'] * 5)))
from legs import Body, euler

def roll_offset(b, s, flat_pos, foot_rot, pivot):
    """FootPos that puts the foot, turned by foot_rot, with its pivot ('ball' or 'heel') where the flat foot's
    pivot would be when the ankle is at flat_pos (all recipe metres). Exact for the rig b."""
    d = b.side[s]; A = d['A']
    pts = np.vstack([x for x in (d['foot'], d['toes']) if len(x)])
    if pivot == 'ball':
        P = d['T'].copy(); P[1] = b.floor
    else:
        P = pts[pts[:, 2] <= pts[:, 2].min() + 0.01]; P = P[P[:, 1].argmin()]
    Ryaw = euler([0, foot_rot[1], 0])
    v = Ryaw @ (A - P)                      # pivot -> ankle, for the foot already turned in/out
    R = euler(foot_rot) @ np.linalg.inv(Ryaw)
    return list(np.round(np.array(flat_pos) + (R @ v - v) / b.sc, 3))

def k(t, v, ease='inout'):
    return [round(t, 4)] + [round(float(x), 3) for x in v] + [ease]

def main():
    tpl = json.load(open(os.path.join(root, '.claude/skills/animate-moves/templates/slash.json')))
    b = Body('welt')        # the standard Star Rail body: 7 of the 14 humanoid rigs share it
    keys = dict(tpl['keys'])
    F = 1 / 60
    # front (left) foot: two steps, both lifted; heel strike on contact (frame 37), flat at 41
    L_front = [0.1, 0.0, 0.2]
    heel_strike = roll_offset(b, 'L', L_front, [-10, 0, 0], 'heel')
    keys['L_FootPos'] = [k(0.18, [0, 0, 0], 'out'), k(0.23, [0.003, 0.012, 0.004], 'inout'), k(0.28, [0.03, 0.04, 0.04]), k(0.38, [0.06, 0, 0.08], 'in'),
                         k(0.55, [0.06, 0, 0.08], 'out'), k(0.585, [0.08, 0.04, 0.14], 'out'), k(37 * F, heel_strike, 'in'),
                         k(41 * F, L_front, 'out'), k(1.25, L_front, 'out'), k(1.30, [0.097, 0.012, 0.193], 'inout'), k(1.36, [0.05, 0.04, 0.1]), k(1.44, [0, 0, 0], 'in')]
    keys['L_Foot'] = [k(0.55, [0, -5, 0], 'out'), k(0.585, [5, 0, 0]), k(37 * F, [-10, 0, 0], 'in'), k(41 * F, [0, 0, 0], 'out'),
                      k(1.25, [0, 0, 0]), k(1.44, [0, 0, 0])]
    # back (right) foot: steps back (lifted), then rises onto its ball as the hips drive forward
    R_back = [-0.04, 0.0, -0.16]
    on_ball = roll_offset(b, 'R', R_back, [20, -25, 0], 'ball')
    keys['R_FootPos'] = [k(0.0, [0, 0, 0], 'out'), k(0.05, [-0.002, 0.012, -0.008], 'inout'), k(0.09, [-0.02, 0.04, -0.08]), k(0.18, R_back, 'in'),
                         k(0.55, R_back, 'out'), k(39 * F, on_ball, 'out'), k(1.15, on_ball, 'out'), k(1.25, R_back, 'inout'),
                         k(1.48, R_back, 'out'), k(1.53, [-0.039, 0.012, -0.156], 'inout'), k(1.58, [-0.02, 0.04, -0.08]), k(1.64, [0, 0, 0], 'in')]
    keys['R_Foot'] = [k(0.18, [0, -30, 0], 'in'), k(0.55, [0, -25, 0], 'out'), k(39 * F, [20, -25, 0], 'out'),
                      k(1.15, [20, -25, 0], 'out'), k(1.25, [0, -25, 0], 'inout'), k(1.48, [0, -25, 0]), k(1.64, [0, 0, 0], 'in')]
    keys['R_Toes'] = [k(0.55, [0, 0, 0], 'out'), k(39 * F, [-20, 0, 0], 'out'), k(1.15, [-20, 0, 0], 'out'), k(1.25, [0, 0, 0])]
    # hips: the template's poses, the end of the wind-up lowered so the legs stay bent, home by 1.7 s
    keys['Hips_pos'] = [k(0.38, [-0.02, -0.06, -0.08]), k(0.55, [-0.02, -0.07, -0.09], 'out'), k(0.62, [0, -0.11, 0.12], 'in'),
                        k(0.74, [0.02, -0.14, 0.15], 'out'), k(1.15, [0.02, -0.14, 0.15], 'out'), k(1.44, [0.01, -0.06, 0.05]),
                        k(1.7, [0, -0.012, 0], 'inout')]
    out = dict(tpl)
    out['name'] = 'D04SlashFeet'
    out['keys'] = keys
    os.makedirs(os.path.join(here, '..', 'D04-example'), exist_ok=True)
    path = os.path.join(here, '..', 'D04-example', 'D04_SlashFeet.json')
    with open(path, 'w') as f:
        f.write('{\n  "name": "D04_SlashFeet", "length": %s, "loop": false, "hold_end": false,\n' % tpl['length'])
        f.write('  "interp": "eased", "side": "right", "base": "stance_relaxed",\n  "keys": {\n')
        f.write(',\n'.join(f'    "{c}": {json.dumps(v)}' for c, v in keys.items()))
        f.write('\n  }\n}\n')
    print('wrote', os.path.relpath(path, root))
    print('heel strike FootPos', heel_strike, ' on the ball FootPos', on_ball)

if __name__ == '__main__':
    main()
