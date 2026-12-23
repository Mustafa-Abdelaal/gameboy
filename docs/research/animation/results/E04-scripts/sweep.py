"""E04 test X2: run quality_checks.run on every catalog clip, clean and with each planted fault (seeded per clip and fault).
Prints how many clips get a FAIL, and which rule fires. Writes ../data/x2_sweep.txt via the shell."""
import os, sys, zlib, collections
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clipdata as cd, quality_checks as qc
FAULTS = [None, 'pop', 'snap', 'jitter', 'twos', 'glide', 'robotic', 'mushy', 'slow']
res = collections.defaultdict(lambda: collections.Counter())
fails_clean = []
seen = set()
for moment, cid, clip in cd.catalog():
    if (cid, clip) in seen or moment in ('ultimate',):
        continue
    seen.add((cid, clip))
    rot0, pos0, n0 = cd.sample(cid, clip)
    group = 'quiet' if moment in qc.QUIET else 'moves'
    for f in FAULTS:
        rot, pos, n, g0 = rot0, pos0, n0, None
        if f:
            rng = np.random.default_rng(zlib.crc32((cid + '/' + clip + '/' + f).encode()))
            rot, pos, n, info = cd.fault(f, rot0, pos0, n0, rng)
            g0 = info if f == 'glide' else None
        lines = qc.run(cid, rot, pos, n, moment, g0)
        key = (group, f or 'clean')
        res[key]['clips'] += 1
        lv = {l for l, _, _ in lines}
        res[key]['FAIL'] += 'FAIL' in lv
        res[key]['WARN only'] += ('WARN' in lv and 'FAIL' not in lv)
        for l, rule, text in lines:
            if l == 'FAIL':
                res[key]['fail:' + rule.split()[0]] += 1
        if not f and 'FAIL' in lv:
            fails_clean += [(cid, clip, moment, rule, text) for l, rule, text in lines if l == 'FAIL']
for key in sorted(res):
    c = res[key]
    print(f'{key[0]:5s} {key[1]:8s} clips {c["clips"]:3d}  with a FAIL {c["FAIL"]:3d}  WARN only {c["WARN only"]:3d}   ' +
          ' '.join(f'{k[5:]}={v}' for k, v in sorted(c.items()) if k.startswith('fail:')))
print('\nFAIL lines on clean Star Rail clips:')
for x in fails_clean:
    print('  ', *x)
