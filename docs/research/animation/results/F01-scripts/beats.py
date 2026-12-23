"""F01: what the body does inside each camera shot of a Star Rail full ultimate.
Usage: python3 -I beats.py <seg_dir> <tracks_dir> <name> ...  (seg_<name>.json from segments.py)"""
import sys, re, json
for name in sys.argv[3:]:
    seg = json.load(open(f'{sys.argv[1]}/seg_{name}.json'))[f'{name}/Ani_Skill03_Full']
    t = open(f'{sys.argv[2]}/{name}_ultimate.tres').read()
    cuts = [int(x) for x in re.search(r'cuts = PackedInt32Array\(([^)]*)\)', t).group(1).split(',') if x.strip()]
    lab, act, fast, hy = seg['labels'], seg['act'], seg['fast'], seg['hipsY']
    n = len(lab); b = [0] + cuts + [n]
    print(f'== {name} ({(n-1)/60:.2f} s, body cuts at {seg["cuts"]})')
    for a, e in zip(b, b[1:]):
        L = lab[a:e]; k = len(L)
        fr = {x: round(100 * L.count(x) / k) for x in ('hold', 'slow', 'FAST')}
        pk = max(range(a, e), key=lambda i: fast[i])
        print(f'  shot {a:3d}-{e-1:3d} ({k:3d} f): hold {fr["hold"]:3d}% slow {fr["slow"]:3d}% fast {fr["FAST"]:3d}%  peak hand/foot {fast[pk]:5.1f} m/s at {pk}  peak body {max(act[a:e]):5.1f} deg/f  hips {min(hy[a:e])*100:6.1f} to {max(hy[a:e])*100:6.1f} cm')
