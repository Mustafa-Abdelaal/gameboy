"""E04 test X1 (own code): which numbers move when a known fault is planted in a good Star Rail clip?
Writes ../data/x1_metrics.json. Run: python3 -I experiments.py"""
import json, os, sys, time, zlib
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clipdata as cd
import metrics as mt

OUT = os.environ.get('E04_OUT', os.path.dirname(os.path.abspath(__file__)))
FAULTS = ['robotic', 'mushy', 'slow', 'jitter', 'pop', 'snap', 'twos', 'glide']
MOMENTS = ['basic', 'light', 'heavy', 'light_hit', 'heavy_hit', 'stagger_start', 'defeat',
           'idle', 'stagger_loop', 'victory', 'stagger_recover', 'revive', 'entrance', 'ultimate']


def main():
    os.makedirs(OUT, exist_ok=True)
    rows = []
    seen = set()
    t0 = time.time()
    for moment, cid, clip in cd.catalog():
        if moment not in MOMENTS or (cid, clip) in seen:
            continue
        seen.add((cid, clip))
        try:
            rot, pos, n = cd.sample(cid, clip)
        except Exception as e:
            print('skip', cid, clip, e, file=sys.stderr); continue
        if n < 20:
            continue
        rng = np.random.default_rng(zlib.crc32((cid + "/" + clip).encode()))
        rec = {'char': cid, 'clip': clip, 'moment': moment, 'frames': n, 'clean': mt.metrics(cid, rot, pos, n)}
        for f in FAULTS:
            r2, p2, n2, info = cd.fault(f, rot, pos, n, rng)
            rec[f] = mt.metrics(cid, r2, p2, n2, glide_f0=info if f == 'glide' else None)
            rec[f + '_info'] = info
        rows.append(rec)
        print(f'{cid:13s} {clip:26s} {moment:15s} n={n:4d}  {time.time() - t0:6.1f}s', flush=True)
    def conv(o):
        if isinstance(o, (np.floating, np.integer)):
            return o.item()
        raise TypeError(type(o))
    json.dump(rows, open(os.path.join(OUT, 'x1_metrics.json'), 'w'), default=conv, indent=1)


if __name__ == '__main__':
    main()
