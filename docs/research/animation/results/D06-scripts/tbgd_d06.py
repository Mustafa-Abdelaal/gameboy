"""D06: join Star Rail's animation sound events (Config/ConfigAnimEvents/*/Audio) with the damage
steps of the same move (taken from D05's tbgd_d05_compact.json). Reads data only, prints tables.
Usage: python3 -I tbgd_d06.py <tbgd_root> <tbgd_d05_compact.json> <out.json>"""
import json, glob, os, re, sys, collections, statistics as stt
root, compact, outp = sys.argv[1:4]
hits = json.load(open(compact))

def audio_events(path):
    d = json.load(open(path))
    out = collections.defaultdict(list)
    for s in d.get('AnimatorStateEvents', []):
        st = s.get('AnimatorStateName') or ''
        t = float(s.get('NormalizedTime') or 0.0)
        for e in s.get('EventList', []):
            n = e.get('SoundName')
            if n:
                out[st].append((round(t, 4), n))
    return {k: sorted(v) for k, v in out.items()}

rows = {}
for kind in ['Avatar', 'Monster']:
    for f in sorted(glob.glob(os.path.join(root, 'Config/ConfigAnimEvents', kind, 'Audio', '*_Audio_AnimEvent.json'))):
        base = os.path.basename(f).replace('_Audio_AnimEvent.json', '')
        ev = audio_events(f)
        rows[f'{kind}:{base}'] = ev
json.dump(rows, open(outp, 'w'), indent=0)

def is_vo(n): return n.lower().startswith('ev_vo') or '_vo_' in n.lower()
# 1. Attacks: Skill01 / Skill02 with damage steps.
print('== Attacks (Skill01 basic, Skill02 skill): where sounds sit against the damage steps')
stats = collections.Counter(); sfx_after = []; vo_start = []; vo_to_hit = []; per = []
for key, h in hits.items():
    kind, base, skill = key.split(':')
    ev = rows.get(f'{kind}:{base}')
    if ev is None:
        stats['no audio file'] += 1; continue
    evs = ev.get(skill, [])
    dmg = h['hits']
    sfx = [t for t, n in evs if not is_vo(n)]
    vo = [t for t, n in evs if is_vo(n)]
    stats['moves'] += 1
    if not evs: stats['no sound events in state'] += 1; continue
    if sfx and all(t < 0.01 for t in sfx): stats['all sfx at start (one baked event)'] += 1
    elif sfx: stats['sfx also later in clip'] += 1
    for t in sfx:
        if t >= 0.01:
            near = min(dmg, key=lambda d: abs(d - t))
            sfx_after.append((round(t - near, 4), key, t, near))
    for t in vo:
        vo_start.append(t); vo_to_hit.append(round(t - dmg[0], 4))
    per.append((key, len(sfx), len(vo), len(dmg)))
for k, v in stats.items(): print(f'  {k}: {v}')
print('  sfx events placed later than the clip start, offset to the nearest damage step (normalized):', len(sfx_after))
if sfx_after:
    offs = [o for o, *_ in sfx_after]
    print('    exact on a damage step (|off|<0.002):', sum(abs(o) < 0.002 for o in offs), ' before:', sum(o <= -0.002 for o in offs), ' after:', sum(o >= 0.002 for o in offs))
    print('    median', stt.median(offs), ' quartiles', [round(q, 4) for q in stt.quantiles(offs, n=4)])
if vo_start:
    print('  voice events:', len(vo_start), ' start time median', round(stt.median(vo_start), 4), ' quartiles', [round(q, 4) for q in stt.quantiles(vo_start, n=4)])
    print('  voice minus first damage step: median', round(stt.median(vo_to_hit), 4), ' quartiles', [round(q, 4) for q in stt.quantiles(vo_to_hit, n=4)], ' voice after first hit:', sum(x > 0 for x in vo_to_hit))
# 2. Other states: reactions, death, turn start.
print('== Other states: first sound time (normalized), sfx and voice')
groups = collections.defaultdict(lambda: {'sfx': [], 'vo': []})
for key, ev in rows.items():
    if not key.startswith('Avatar'): continue
    for st, evs in ev.items():
        g = re.sub(r'\d+', '#', st)
        for t, n in evs:
            groups[g]['vo' if is_vo(n) else 'sfx'].append(t)
for g in ['Skill#_Ready', 'Skill#toSkill#', 'Hit_H', 'Hit', 'Stagger', 'Stagger_Recover', 'Die', 'Die_Hit', 'Revive', 'Appear']:
    d = groups.get(g)
    if not d: continue
    line = f'  {g}:'
    for k in ['sfx', 'vo']:
        v = d[k]
        if v: line += f' {k} n={len(v)} median={round(stt.median(v),4)} max={round(max(v),4)};'
    print(line)
