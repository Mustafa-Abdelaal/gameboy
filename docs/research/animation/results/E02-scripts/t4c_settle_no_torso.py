"""T4c: settle keys on the arms, neck and head only (the torso keeps its stagger keys), to keep the torso braking at contact."""
import sys, os, json
sys.path.insert(0, os.path.dirname(__file__))
import polish as P, recipe
TPL = os.environ.get('GAMEBOY_REPO', '/home/claude/gameboy') + '/.claude/skills/animate-moves/templates/'
rig = recipe.Rig('saber')
NO_TORSO = {k: v for k, v in P.SETTLE.items() if k not in ('Hips', 'Hips_pos', 'Spine', 'Chest', 'UpperChest')}
for name in ['slash', 'overhead_chop', 'punch']:
    r = json.load(open(TPL + name + '.json')); ci = P.find_contact(r)
    rr = P.add_settle(P.stagger_relative(r), NO_TORSO)
    d, n = P.eval_dense(rr); Pp, G = P.solve_dense(rig, d, n)
    m = P.metrics(rig, Pp, G, n, '')
    sm = P.settle_metrics(rig, G, n, rr, ci + 3)
    ov = {b: round(v['over'], 1) for b, v in sm.items()}; sec = max(v['second'] for v in sm.values())
    print(f"{name:14} hand {m['peak']:.1f} m/s, fast part {m['burst']} f, A06 step ratio {m['arc_hand']['step_ratio']:.1f}, tip spike {m['arc_tip']['fast_spike']:.0f}, "
          f"hips/chest speed at contact {m['parts']['Hips']['spd_at_f0']:.2f}/{m['parts']['Chest']['spd_at_f0']:.2f}; overshoot deg {ov}; largest 2nd swing {sec:.1f}")
    json.dump(rr, open(f'out/{name}_polished_armhead.json', 'w'), indent=1)
