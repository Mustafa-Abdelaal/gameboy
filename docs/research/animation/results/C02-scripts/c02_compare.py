"""C02: basic attack (Ani_Skill01) against skill (Ani_Skill02 and other skill clips) for Star Rail heroes.
Reads the output of c02_measure.py (<all.jsonl> and <all.jsonl>.curves.json).
Usage: python3 -I c02_compare.py <all.jsonl>"""
import sys, json, statistics as st

rows = {(r['char'], r['clip']): r for r in map(json.loads, open(sys.argv[1]))}
cv = json.load(open(sys.argv[1] + '.curves.json'))
HEROES = ['welt', 'archer', 'saber', 'mydei', 'phainon', 'gilgamesh']
PAIRS = [(h, 'Ani_Skill01', 'Ani_Skill02') for h in HEROES] + [('saber', 'Ani_Skill01', 'Ani_Skill01_V2'), ('mydei', 'Ani_Skill01', 'Ani_Skill22')]


def main_strike(k):
    d = cv[k]
    f = d['fast']; bm = d['body_max']; n = len(f)
    i = max(range(n), key=lambda j: f[j])
    # hold after the main strike: first run of body under 1 deg/frame that starts within 30 frames
    hold = 0; j = i + 1
    while j < n and bm[j] >= 1.0 and j < i + 30: j += 1
    s = j
    while j < n and bm[j] < 1.0: j += 1
    hold = j - s if s < n and bm[s] < 1.0 else 0
    # wind-up: frames from the last moment before i where the body was under 1 deg/frame, or from the start
    w = i
    for j in range(i - 1, -1, -1):
        if bm[j] < 1.0: w = i - j; break
    # a "loaded" wait: longest run under 25% of the main strike speed inside the 40 frames before the rise
    a = i
    while a > 0 and f[a - 1] >= 0.25 * f[i]: a -= 1
    return dict(main_at=i, main_mps=round(f[i], 1), hold_after_main=hold, rise=i - a,
                drop_cm=round(-min(d['hips_y']) * 100), rise_cm=round(max(d['hips_y']) * 100),
                pose_at_main=round(d['dist'][i], 1))


def line(h, c):
    r = rows[(h, c)]; m = main_strike(f'{h}/{c}')
    return dict(hero=h, clip=c, frames=r['frames'], strikes=len(r['strike_peaks']), main_at=m['main_at'], main_mps=m['main_mps'],
                rise=m['rise'], hold=m['hold_after_main'], pose_peak=r['pose_dist_peak_deg'], pose_at_main=m['pose_at_main'],
                drop_cm=m['drop_cm'], up_cm=m['rise_cm'], fwd_m=r['hips_out_m'], hips_turn=r['hips_turn_range_deg'],
                chest_turn=r['chest_turn_range_deg'], twist=r['twist_range_deg'], hand_over_head_cm=round(r['hand_over_head_m'] * 100),
                deg_per_s=int(r['body_deg_per_s']), tilt=r['trunk_tilt_max_deg'], used=r['turn_frames_used'])


cols = ['frames', 'strikes', 'main_at', 'main_mps', 'rise', 'hold', 'pose_peak', 'drop_cm', 'up_cm', 'fwd_m', 'hips_turn', 'chest_turn', 'twist', 'tilt', 'used', 'hand_over_head_cm', 'deg_per_s']
print('| hero | clip | ' + ' | '.join(cols) + ' |')
print('|' + '---|' * (len(cols) + 2))
ratios = {c: [] for c in cols}
for h, b, s in PAIRS:
    lb, ls = line(h, b), line(h, s)
    for L in (lb, ls):
        print(f"| {L['hero']} | {L['clip'][4:]} | " + ' | '.join(str(L[c]) for c in cols) + ' |')
    if s == 'Ani_Skill02':
        for c in cols:
            if isinstance(lb[c], (int, float)) and lb[c]:
                ratios[c].append(ls[c] / lb[c])
print()
print('Median skill/basic ratio over the 6 heroes (Ani_Skill02 / Ani_Skill01):')
for c in cols:
    if ratios[c]:
        print(f'  {c}: median {st.median(ratios[c]):.2f}, range {min(ratios[c]):.2f} to {max(ratios[c]):.2f}, n={len(ratios[c])}')

print()
print('Before and after the main blow (frames), and the longest near-still wait (every main bone under 3 deg/frame) in the 90 frames before it:')
print('| hero | clip | frames | main blow at | after it | wait before it |')
print('|---|---|---|---|---|---|')
for h, b, s in PAIRS:
    for c in (b, s):
        d = cv[f'{h}/{c}']; f = d['fast']; bm = d['body_max']; n = len(f)
        i = max(range(n), key=lambda j: f[j])
        best = cur = 0
        for j in range(max(0, i - 90), i):
            cur = cur + 1 if bm[j] < 3.0 else 0; best = max(best, cur)
        print(f'| {h} | {c[4:]} | {n-1} | {i} | {n-1-i} | {best} |')
