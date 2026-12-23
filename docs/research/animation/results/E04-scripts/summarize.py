"""E04 test X1 summary: for each number and each planted fault,
 paired = share of clips where the number moved the 'worse' way (decided before looking),
 AUC    = chance that a random faulty clip scores worse than a random clean clip (0.5 = useless, 1 = perfect),
 split by group (strikes and hits vs quiet clips). Also prints Star Rail ranges per moment for limits."""
import json, os, sys
import numpy as np

D = os.path.join(os.environ.get('E04_OUT', os.path.dirname(os.path.abspath(__file__))), 'x1_metrics.json')
rows = json.load(open(D))
FAULTS = ['robotic', 'mushy', 'slow', 'jitter', 'pop', 'snap', 'twos', 'glide']
# +1: higher is worse; -1: lower is worse
WORSE = {'ldlj': -1, 'sparc': -1, 'mean_jerk': +1, 'mean_acc': +1, 'hf_share': +1, 'reversal_frac': +1,
         'pop_ratio': +1, 'spike_score': +1, 'snap_score': +1, 'glide_m': +1, 'lone_slide_m': +1, 'max_step60': +1, 'repeat_frac': +1, 'skate_ratio': +1, 'slide_run_m': +1,
         'peak_ratio': -1, 'burst_frames': +1, 'still_frac': -1}
GROUPS = {'moves': {'basic', 'light', 'heavy', 'light_hit', 'heavy_hit', 'stagger_start', 'defeat',
                    'stagger_recover', 'revive', 'entrance', 'ultimate'},
          'quiet': {'idle', 'stagger_loop', 'victory'}}


def auc(clean, bad, sign):
    c = np.array([x for x in clean if x is not None and np.isfinite(x)]) * sign
    b = np.array([x for x in bad if x is not None and np.isfinite(x)]) * sign
    if len(c) == 0 or len(b) == 0:
        return np.nan
    gt = (b[:, None] > c[None, :]).mean(); eq = (b[:, None] == c[None, :]).mean()
    return gt + 0.5 * eq


def paired(rs, m, f, sign):
    ok = 0; tot = 0
    for r in rs:
        a = r['clean'].get(m); b = r[f].get(m)
        if a is None or b is None or not np.isfinite(a) or not np.isfinite(b):
            continue
        tot += 1; ok += (b - a) * sign > 1e-9
    return ok / tot if tot else np.nan


for g, ms in GROUPS.items():
    rs = [r for r in rows if r['moment'] in ms]
    print(f'\n=== group {g}: {len(rs)} clips   cells: paired worse-rate / AUC')
    print('number'.ljust(15) + ''.join(f.rjust(13) for f in FAULTS))
    for m, sign in WORSE.items():
        line = m.ljust(15)
        for f in FAULTS:
            p = paired(rs, m, f, sign); a = auc([r['clean'][m] for r in rs], [r[f][m] for r in rs], sign)
            line += f'{p:6.2f}/{a:5.2f}'.rjust(13)
        print(line)

print('\n=== Star Rail clean ranges per moment: median (min to max)')
keys = ['max_step60', 'max_step30', 'pop_ratio', 'spike_score', 'snap_score', 'glide_m', 'lone_slide_m', 'reversal_frac', 'repeat_frac', 'skate_ratio', 'slide_run_m',
        'peak_ratio', 'burst_frames', 'still_frac', 'ldlj', 'sparc', 'hf_share']
order = ['idle', 'stagger_loop', 'victory', 'basic', 'light', 'heavy', 'ultimate', 'light_hit', 'heavy_hit',
         'stagger_start', 'stagger_recover', 'defeat', 'revive', 'entrance']
for k in keys:
    print(f'\n{k}')
    for mo in order:
        v = [r['clean'][k] for r in rows if r['moment'] == mo and r['clean'][k] is not None and np.isfinite(r['clean'][k])]
        if v:
            print(f'  {mo:16s} n={len(v):2d}  {np.median(v):8.3f}  ({min(v):8.3f} to {max(v):8.3f})')
