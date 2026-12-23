"""T4d: the final script output (cli_*.json): hit frame, tip turn-backs, bend spikes, against the templates."""
import sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import polish as P, recipe, measure
TPL = os.environ.get('GAMEBOY_REPO', '/home/claude/gameboy') + '/.claude/skills/animate-moves/templates/'
rig = recipe.Rig('saber')
for name in ['slash', 'overhead_chop', 'punch']:
    for label, path in [('template', TPL + name + '.json'), ('polished', f'out/cli_{name}.json')]:
        r = json.load(open(path)); d, n = P.eval_dense(r); Pp, G = P.solve_dense(rig, d, n)
        m = P.metrics(rig, Pp, G, n, '')
        tp = measure.tip_path(rig.c, G, Pp, 'R'); st = np.diff(tp, axis=0); L = np.linalg.norm(st, axis=1)
        revs = [(k + 1, round(min(L[k], L[k + 1]) * 100, 1)) for k in range(len(st) - 1) if L[k] > 1e-5 and L[k + 1] > 1e-5 and np.dot(st[k], st[k + 1]) < 0 and min(L[k], L[k + 1]) > 0.02]
        print(f"{name:14} {label:9} hand fastest frame {m['f0']}, {m['peak']:.1f} m/s; tip fast-part bend spike {m['arc_tip']['fast_spike']:.0f}; "
              f"tip turn-backs over 90 deg while moving > 2 cm/frame (frame, cm): {revs}")
