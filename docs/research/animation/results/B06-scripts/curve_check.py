"""Hips travel over time in a recipe, using lint_recipe.py's own easing maths."""
import json, sys, math
sys.path.insert(0, __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '../../../../../tools/anim'))
import lint_recipe as L
r = json.load(open(sys.argv[1]))
ch = sys.argv[2] if len(sys.argv) > 2 else 'Hips_pos'
base = L.load_stance(r['base'])
keys = [[0.0, base.get(ch, [0, 0, 0]), None]]
for k in r['keys'][ch]:
    ease = k[4] if len(k) > 4 else None
    keys.append([k[0], k[1:4], ease])
keys.append([r['length'], base.get(ch, [0, 0, 0]), 'inout'])
p0 = keys[0][1]
peak = max(math.dist(k[1], p0) for k in keys)
for f in range(0, int(r['length'] * 60) + 1, 3):
    t = f / 60
    v = L.evaluate(keys, t, 'eased')
    print(f'frame {f:3d}  {math.dist(v, p0) / peak * 100:5.1f} %')
