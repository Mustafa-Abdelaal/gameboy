"""Per-frame movement by phase of B05AfterHitHeavy, using the lint script's own curve maths.
Usage: python3 -I speeds.py <repo>/tools/anim/lint_recipe.py <recipe.json>"""
import sys, json, importlib.util
spec = importlib.util.spec_from_file_location('lint', sys.argv[1]); L = importlib.util.module_from_spec(spec); spec.loader.exec_module(L)
r = json.load(open(sys.argv[2]))
base = L.load_stance(r.get('base', 'stance_relaxed')) if hasattr(L, 'load_stance') else {}
chans = L.channels_of(r, base)
n = int(round(r['length'] * 60))
PH = [("wind-up 0-16", 0, 16), ("wait 16-22", 16, 22), ("strike 22-26", 22, 26), ("follow 26-38", 26, 38),
      ("guard 38-52", 38, 52), ("hold 52-92", 52, 92), ("home 92-%d" % n, 92, n)]
for ch in ['Hips_pos', 'Hips', 'R_UpperArm', 'L_FootPos', 'Head']:
    s = [L.evaluate(chans[ch], f / 60, r.get('interp', 'cubic')) for f in range(n + 1)]
    sp = [L.change(ch, s[i], s[i + 1]) for i in range(n)]
    print(f"{ch:10}", " | ".join(f"{name} {max(sp[a:b]):.3f}" for name, a, b in PH))
