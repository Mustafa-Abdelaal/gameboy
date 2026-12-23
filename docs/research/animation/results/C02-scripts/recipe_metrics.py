"""C02: the same body measures as c02_measure.py, read from a recipe's own curves (lint's maths, no model built).
Usage: python3 -I recipe_metrics.py <repo> <recipe.json> [...]"""
import sys, json, os
sys.path.insert(0, os.path.join(sys.argv[1], 'tools', 'anim'))
import lint_recipe as L
for p in sys.argv[2:]:
    r = json.load(open(p)); base = L.load_stance(r.get('base', 'stance_relaxed'))
    chans = L.channels_of(r, base)
    length = float(r['length']); n = L.frames(length)
    eased = any(k[2] for lst in chans.values() for k in lst)
    interp = 'eased' if eased else r.get('interp', 'cubic')
    ev = lambda c: [L.evaluate(chans[c], min(i / L.FPS, length), interp) for i in range(n + 1)]
    hp = ev('Hips_pos'); hr = ev('Hips')
    ua = ev('R_UpperArm'); sp = [L.change('R_UpperArm', a, b) for a, b in zip(ua, ua[1:])]
    pk = max(range(len(sp)), key=lambda i: sp[i])
    back = [sum(ev(c)[i][1] for c in ('Spine', 'Chest', 'UpperChest')) for i in range(n + 1)]
    ys = [v[1] for v in hp]; zs = [v[2] for v in hp]; yaw = [v[1] for v in hr]
    print(f"{r['name']}: {n} frames; upper arm top {sp[pk]:.1f} deg/frame at frame {pk+1}; hips down {-min(ys)*100:.0f} cm, "
          f"back {-min(zs)*100:.0f} cm, forward {max(zs)*100:.0f} cm (travel {(max(zs)-min(zs))*100:.0f} cm); hips turn {min(yaw):.0f} to {max(yaw):.0f} "
          f"(range {max(yaw)-min(yaw):.0f}); back twist {min(back):.0f} to {max(back):.0f}")
