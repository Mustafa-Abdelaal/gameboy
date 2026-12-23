"""T1b: does the torso's 'inout' at contact (A06 rule 3) cost hand speed? Relative stagger with and without it."""
import sys, os, json
sys.path.insert(0, os.path.dirname(__file__))
import polish as P, recipe
TPL = os.environ.get('GAMEBOY_REPO', '/home/claude/gameboy') + '/.claude/skills/animate-moves/templates/'
rig = recipe.Rig('saber')
for name in ['slash', 'overhead_chop', 'punch']:
    r = json.load(open(TPL + name + '.json')); ci = P.find_contact(r)
    g = round((r['keys']['R_UpperArm'][ci][0] - r['keys']['R_UpperArm'][ci-1][0]) * 60)
    for te in ('inout', 'in'):
        t = {}
        for ch, s in P.STAGGER.items():
            s = dict(s); s['lead'] = g if ch in ('R_Shoulder','R_UpperArm','R_LowerArm','R_Hand') else max(g, g + s['lead'] - 5); t[ch] = s
        rr = P.stagger(r, t, torso_ease=te)
        d, n = P.eval_dense(rr); Pp, G = P.solve_dense(rig, d, n)
        m = P.metrics(rig, Pp, G, n, '')
        hips = m['parts'].get('Hips', {}).get('spd_at_f0'); ch_ = m['parts'].get('Chest', {}).get('spd_at_f0')
        print(f"{name:14} torso ease '{te}': hand {m['peak']:.1f} m/s, fast part {m['burst']} f, step ratio {m['step_ratio']:.1f}, hips/chest speed at contact {hips:.2f}/{ch_:.2f}, tip spike {m['arc_tip']['fast_spike']:.0f}")
