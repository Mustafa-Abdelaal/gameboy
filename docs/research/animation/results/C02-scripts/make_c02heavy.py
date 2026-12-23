"""Build C02 worked example C02SkillLunge from A03's heavy (docs/research/animation/results/A03-timing-and-spacing.md, section 5).
Same times as A03's heavy; only the size changes: deeper coil, weight drop, a step back then a lunge, a longer arc, a low held finish.
Usage: python3 -I make_c02heavy.py <A03Heavy.json> <out.json>"""
import json, sys, copy
src = json.load(open(sys.argv[1]))
out = copy.deepcopy(src)
out['name'] = 'C02SkillLunge'
k = out['keys']
def setk(ch, t, vals):
    for key in k[ch]:
        if abs(key[0] - t) < 1e-3:
            n = len(vals); key[1:1 + n] = vals; return
    raise SystemExit(f'no key {ch} {t}')
# hips: (x, y, z) metres, y down = negative, z forward = positive
setk('Hips_pos', 0.4,    [-0.02, -0.10, -0.16])   # wind-up: 10 cm down, 16 cm back (A03: 6 down, 8 back)
setk('Hips_pos', 0.6333, [-0.02, -0.11, -0.18])   # wait, creeping
setk('Hips_pos', 0.7167, [0.0, -0.17, 0.20])      # contact: 17 cm down, 20 cm forward
setk('Hips_pos', 0.9,    [0.02, -0.22, 0.30])     # follow-through: lunge, 22 cm down, 30 cm forward
setk('Hips_pos', 1.3667, [0.02, -0.21, 0.29])     # low held finish (slight drift)
setk('Hips', 0.4, [0, -34, 0]); setk('Hips', 0.6333, [0, -37, 0])   # coil 34-37 deg (A03: 22)
setk('Hips', 0.7167, [5, 8, 0]); setk('Hips', 0.9, [8, 28, 0]); setk('Hips', 1.3667, [8, 28, 0])
for ch, a, b in [('Spine', -11.0, -12.0), ('Chest', -11.0, -12.0), ('UpperChest', -9.0, -10.0)]:
    times = [key[0] for key in k[ch]]
    setk(ch, times[0], [-3.0, a, 0.0]); setk(ch, times[1], [-3.5, b, 0.0])          # back twist 31-34 deg (limit 35)
    setk(ch, times[3], [8.0, 10.5, 0.0]); setk(ch, times[4], [8.5, 10.5, 0.0])     # lean into the lunge
# longer arc for the sword arm: higher and further back in the wind-up, further through after contact
setk('R_UpperArm', 0.4333, [-30, 0, -82]); setk('R_UpperArm', 0.6667, [-33, 0, -86])
setk('R_UpperArm', 0.9, [40, 112, 0]); setk('R_UpperArm', 1.3667, [40, 112, 0])
# wider stance: back foot further back, front foot steps into the lunge
setk('R_FootPos', 0.4, [-0.04, 0, -0.22]); setk('R_FootPos', 0.6333, [-0.04, 0, -0.22])
setk('R_FootPos', 0.7167, [-0.04, 0, -0.20]); setk('R_FootPos', 0.9, [-0.04, 0, -0.20]); setk('R_FootPos', 1.3667, [-0.04, 0, -0.20])
setk('L_FootPos', 0.7167, [0.10, 0, 0.30]); setk('L_FootPos', 0.9, [0.10, 0, 0.34]); setk('L_FootPos', 1.3667, [0.10, 0, 0.34])
json.dump(out, open(sys.argv[2], 'w'), indent=1)
print('wrote', sys.argv[2])
