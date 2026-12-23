"""T3: stagger + spring-after-contact on real templates (Saber's skeleton), measured like A06.
Spring numbers per part come from the T2 sweep (r = 1: no lag on the curve it follows)."""
import sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import polish as P, recipe
TPL = os.environ.get('GAMEBOY_REPO', '/home/claude/gameboy') + '/.claude/skills/animate-moves/templates/'
rig = recipe.Rig('saber')
SPRING = {  # f (cycles a second), z (damping ratio)
  'Hips': (3.0, 0.7), 'Hips_pos': (3.0, 0.7), 'Spine': (2.8, 0.7), 'Chest': (2.8, 0.7), 'UpperChest': (2.5, 0.65),
  'Neck': (2.2, 0.55), 'Head': (2.0, 0.5),
  'R_Shoulder': (2.2, 0.6), 'R_UpperArm': (1.8, 0.55), 'R_LowerArm': (1.7, 0.55), 'R_Hand': (2.5, 0.6),
  'L_UpperArm': (1.8, 0.55), 'L_LowerArm': (1.7, 0.55), 'L_Shoulder': (2.2, 0.6), 'L_Hand': (2.5, 0.6),
}
def springify(r, dense, n, table=SPRING, fade=12):
    ci = P.find_contact(r); tc = r['keys']['R_UpperArm'][ci][0]; ic = int(round(tc*60))
    out = {}
    for c, v in dense.items():
        if c in table:
            f, z = table[c]
            # each part's own contact: its contact key time (after stagger) or the arm's
            lst = r['keys'].get(c)
            i0 = int(round(lst[ci][0]*60)) if lst and len(lst) > ci else ic
            y = P.spring_after(v, i0, f, z, 1.0)
            out[c] = P.fade_to(v, y, n - fade, fade)
        else:
            out[c] = v
    return out
if __name__ == '__main__':
    res = []
    for name in ['slash', 'overhead_chop', 'punch']:
        r = json.load(open(TPL + name + '.json'))
        st = P.stagger_relative(r)
        for label, rr, spring in [('template', r, False), ('relative stagger', st, False), ('relative stagger + spring', st, True), ('spring only', r, True)]:
            d, n = P.eval_dense(rr)
            if spring: d = springify(rr, d, n)
            Pp, G = P.solve_dense(rig, d, n)
            m = P.metrics(rig, Pp, G, n, f'{name}: {label}'); P.show(m); res.append(m)
            if spring and label.startswith('relative'):
                pass
    json.dump(res, open('out/t3.json', 'w'), default=float, indent=1)
