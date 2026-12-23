"""How much a held aim or charge pose still moves. Own code for C07."""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import c07_lib as L
os.environ.setdefault('GAMEBOY_REPO', '.')
for src in sys.argv[1:]:
    rng = None
    if '@' in src: src, rng = src.split('@'); a, e = map(int, rng.split('-'))
    b, n, h = L.load(src); s = L.signals(b, n)
    if rng is None: a, e = 0, n-1
    out = [f'{src.split("/")[-1]} f{a}-{e} ({e-a+1}f):']
    for side in ['Left', 'Right']:
        r = s[side+'_rel'][a:e+1]; span = (r.max(0)-r.min(0))*100
        out.append(f'{side[0]} hand range cm x{span[0]:.1f} y{span[1]:.1f} z{span[2]:.1f} maxspd {s[side+"_speed"][a:e+1].max():.2f}')
    mt = s['max_turn'][a:e+1]
    out.append(f'max turn mean {mt.mean():.2f} max {mt.max():.2f} deg/f; chest range yaw {np.ptp(s["shoulder_yaw"][a:e+1]):.1f} lean {np.ptp(s["lean_fwd"][a:e+1]):.1f}; hips range cm {np.ptp(s["hips_pos"][a:e+1],0).round(3)*100}')
    print('  '.join(out))
