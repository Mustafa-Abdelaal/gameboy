"""F04: summary numbers from f04_tbgd.py output. usage: python3 -I f04_stats.py <rows.json> [lens.json]"""
import json, sys, statistics as S, collections
rows = json.load(open(sys.argv[1]))
lens = json.load(open(sys.argv[2])) if len(sys.argv) > 2 else {}
def med(x): return round(S.median(x), 3) if x else None
def q(x):
    if not x: return None
    x = sorted(x); return (round(x[0],3), round(x[len(x)//4],3), round(S.median(x),3), round(x[3*len(x)//4],3), round(x[-1],3))
out = {}
for sk in ('Skill01', 'Skill02', 'Skill03'):
    have = [h for h in rows if sk in rows[h] and any(e['k'] == 'hit' for e in rows[h][sk])]
    r = collections.Counter(); blur_len = []; blur_dur = []; blur_off = []; blur_iter = []; blur_rad = []; dim_t = []; dim_fade = []; dim_rev_fade = []
    dim_start_vs_hit = []; dim_rev_vs_last = []; slow_vs_last = []; hits_with_blur = 0; hits_total = 0; blur_on_hit = 0; blur_total = 0
    blur_before = []; who = collections.defaultdict(list)
    for h in have:
        ev = sorted(rows[h][sk], key=lambda e: (e['t'], e['s']))
        hits = sorted(set(e['t'] for e in ev if e['k'] == 'hit'))
        hits_total += len(hits)
        ons = [e for e in ev if e['k'] == 'blur' and e['p'].get('Active', True) is not False]
        offs = [e for e in ev if e['k'] == 'blur' and e['p'].get('Active', True) is False]
        if ons: r['blur'] += 1; who['blur'].append(h)
        for e in ons:
            blur_total += 1
            p = e['p']; blur_iter.append(p.get('Iteration', 0)); blur_rad.append(p.get('BlurRadius', 1))
            if p.get('Duration') is not None: blur_dur.append(p['Duration'])
            later = [o['t'] for o in offs if o['t'] >= e['t']]
            if later and p.get('Duration') is None: blur_len.append(later[0] - e['t'])
            near = min(hits, key=lambda x: abs(x - e['t']))
            blur_off.append(e['t'] - near)
            if abs(e['t'] - near) < 1e-6: blur_on_hit += 1
        for x in hits:
            if any(abs(e['t'] - x) < 0.02 for e in ons): hits_with_blur += 1
        dims = [e for e in ev if e['k'] in ('dim', 'dim_auto') and not e['p'].get('IsRevert')]
        revs = [e for e in ev if e['k'] == 'dim' and e['p'].get('IsRevert')]
        if dims: r['dim'] += 1; who['dim'].append(h)
        for e in dims:
            if e['p'].get('TargetIntensity') is not None: dim_t.append(e['p']['TargetIntensity'])
            fd = e['p'].get('FadeDuration', e['p'].get('FadeIn'))
            if fd is not None: dim_fade.append(fd)
        if dims: dim_start_vs_hit.append(dims[0]['t'] - hits[0])
        for e in revs:
            if e['p'].get('FadeDuration') is not None: dim_rev_fade.append(e['p']['FadeDuration'])
        if revs: dim_rev_vs_last.append(revs[-1]['t'] - hits[-1])
        for k in ('grade', 'screen', 'transfer', 'gslow'):
            if any(e['k'] == k for e in ev): r[k] += 1; who[k].append(h)
        sl = [e for e in ev if e['k'] == 'slow']
        if sl: r['slow'] += 1; slow_vs_last.append(sl[0]['t'] - hits[-1])
    out[sk] = dict(heroes=len(have), uses=dict(r), blurs=blur_total, blur_on_hit_clock=blur_on_hit, hits=hits_total,
                   hits_with_blur=hits_with_blur, blur_len_norm=q(blur_len), blur_duration_s=q(blur_dur), blur_offset_from_nearest_hit=q(blur_off),
                   blur_iterations=collections.Counter(blur_iter).most_common(), blur_radius=collections.Counter(blur_rad).most_common(),
                   dim_target=q(dim_t), dim_fade_in_s=q(dim_fade), dim_fade_back_s=q(dim_rev_fade), dim_start_minus_first_hit=q(dim_start_vs_hit),
                   dim_revert_minus_last_hit=q(dim_rev_vs_last), slow_minus_last_hit=q(slow_vs_last), who={k: v for k, v in who.items() if k != 'blur' and k != 'dim'})
print(json.dumps(out, indent=1))
