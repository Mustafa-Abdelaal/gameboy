"""T4b: stop order and overshoot measured against the held pose, for template / stagger / stagger+settle / spring."""
import sys, os, json
sys.path.insert(0, os.path.dirname(__file__))
import polish as P, recipe, t3_spring_clip as T3
TPL = os.environ.get('GAMEBOY_REPO', '/home/claude/gameboy') + '/.claude/skills/animate-moves/templates/'
rig = recipe.Rig('saber'); allres = {}
for name in ['slash', 'overhead_chop', 'punch']:
    r = json.load(open(TPL + name + '.json')); ci = P.find_contact(r)
    st = P.stagger_relative(r); ss = P.add_settle(st)
    for label, rr, hold_idx, spring in [('template', r, ci + 2, False), ('relative stagger', st, ci + 2, False),
                                        ('stagger + settle keys', ss, ci + 3, False), ('stagger + spring after contact', st, ci + 2, True)]:
        d, n = P.eval_dense(rr)
        if spring: d = T3.springify(rr, d, n)
        Pp, G = P.solve_dense(rig, d, n)
        m = P.metrics(rig, Pp, G, n, f'{name}: {label}')
        print(f"\n## {m['label']}: hand {m['peak']:.1f} m/s, fast part {m['burst']} f, jump {m['jump']:.2f} m, step ratio {m['step_ratio']:.1f}, tip fast-part spike {m['arc_tip']['fast_spike']:.0f}, tip reversal {m['arc_tip']['rev_cm']:.1f} cm")
        sm = P.settle_metrics(rig, G, n, rr, hold_idx); P.show_settle(sm)
        allres[m['label']] = dict(m=m, settle=sm)
json.dump(allres, open('out/t4b.json', 'w'), default=float, indent=1)
