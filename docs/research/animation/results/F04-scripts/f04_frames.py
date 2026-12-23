"""F04: the screen-effect steps of heroes whose clip lengths we have, in frames at 60 per second.
usage: python3 -I f04_frames.py <rows.json> <lens.json>"""
import json, sys
rows = json.load(open(sys.argv[1])); lens = json.load(open(sys.argv[2]))
names = {'welt': 'Welt', 'archer': 'Archer', 'saber': 'Saber', 'mydei': 'Mydei', 'phainon': 'Phainon', 'gilgamesh': 'Gilgamesh'}
clip = {'Skill01': 'Ani_Skill01', 'Skill02': 'Ani_Skill02', 'Skill03': 'Ani_Skill03_Full'}
for k, h in names.items():
    for sk, c in clip.items():
        L = lens.get(k, {}).get(c)
        if not L or sk not in rows.get(h, {}): continue
        ev = sorted(rows[h][sk], key=lambda e: (e['t'], e['s']))
        parts = []
        for e in ev:
            if e['k'] not in ('hit', 'blur', 'dim', 'dim_auto', 'slow', 'grade', 'screen', 'gslow'): continue
            f = round(e['t'] * L * 60 + e['s'] * 60)
            p = e.get('p') or {}
            tag = e['k']
            if e['k'] == 'blur': tag = 'blur off' if p.get('Active') is False else 'blur on(r%s,i%s,%s)' % (p.get('BlurRadius', 1), p.get('Iteration'), ('%ss' % p['Duration']) if p.get('Duration') else '')
            if e['k'] in ('dim', 'dim_auto'): tag = 'dim back %ss' % p.get('FadeDuration') if p.get('IsRevert') else 'dim to %s in %ss' % (p.get('TargetIntensity'), p.get('FadeDuration', p.get('FadeIn')))
            if e['k'] == 'slow': tag = 'slow x%s %ss' % (p.get('TimeScale'), p.get('UnscaledDuration'))
            parts.append('%d %s' % (f, tag))
        print('%-9s %s (%d f): %s' % (h, sk, round(L * 60), ' | '.join(parts)))
