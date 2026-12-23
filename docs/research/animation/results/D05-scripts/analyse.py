"""D05: offsets of Star Rail anim-event effects from the next damage step, by effect kind.
Usage: python3 -I analyse.py <tbgd_d05.json> [frames_per_clip=146]"""
import json, sys, collections, statistics as S
d = json.load(open(sys.argv[1])); L = float(sys.argv[2]) if len(sys.argv) > 2 else 146.0
def q(v):
    v = sorted(v)
    if not v: return '-'
    n = len(v)
    return f"n={n} med {S.median(v):+.0f} q1 {v[n//4]:+.0f} q3 {v[(3*n)//4]:+.0f} min {v[0]:+.0f} max {v[-1]:+.0f}"
for kind in ['Avatar', 'Monster']:
  for skill in ['Skill01', 'Skill02']:
    by = collections.defaultdict(list); first = collections.defaultdict(list); names = collections.defaultdict(collections.Counter)
    for k, r in d.items():
        kk, base, sk = k.split(':')
        if kk != kind or sk != skill: continue
        hits = sorted(set(round(h, 4) for h in r['hits']))
        for e in r['anim_fx']:
            if e['type'] != 'TriggerEffect': continue
            nxt = [h for h in hits if h >= e['t'] - 1e-6]
            if not nxt: by[e['cat'] + '(after last hit)'].append((e['t'] - hits[-1]) * L); continue
            by[e['cat']].append((e['t'] - nxt[0]) * L)
            names[e['cat']][e['fx'].split('_00_')[-1] if '_00_' in e['fx'] else e['fx']] += 1
    print(f"\n### {kind} {skill}: anim-event effect start minus the next damage step, in frames (x{L:.0f})")
    for c in sorted(by, key=lambda c: -len(by[c])):
        print(f"{c:22} {q(by[c])}   e.g. {', '.join(n for n,_ in names[c].most_common(4))}")
# hit properties
print("\n### Hit properties on damage steps (Avatar Skill01)")
hc = collections.Counter(); slow = collections.Counter(); angh = collections.Counter(); angv = collections.Counter(); hgt = collections.Counter(); heroes_eff=0; heroes=0
for k, r in d.items():
    if not k.startswith('Avatar:') or not k.endswith('Skill01'): continue
    heroes += 1; heroes_eff += any(h['hit_effect'] for h in r['hitprops'])
    for h in r['hitprops']:
        hc[bool(h['hit_effect'])] += 1; slow[h['slow']] += 1; angh[h['ang_h']] += 1; angv[h['ang_v']] += 1; hgt[h['height']] += 1
print('damage steps with a HitEffect', dict(hc), '| heroes with one', heroes_eff, 'of', heroes)
print('HitTimeSlowType', slow.most_common()); print('HitAngleHorizontal', angh.most_common(10)); print('HitAngleVertical', angv.most_common(10)); print('HitEffectHeight', hgt.most_common(8))
