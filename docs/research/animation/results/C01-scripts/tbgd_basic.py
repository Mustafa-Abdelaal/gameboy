"""C01: read HSR basic-attack (Skill01) timing from Dimbreath/TurnBasedGameData ability JSON (own code).
Walks each ability's task list in order; the 'clock' is the last WaitAnimState NormalizedTimeEnd on state Skill01.
Records the clock at every DamageByAttackProperty / SkillPerformFinish, plus effect paths."""
import json, sys, glob, os, re
def walk(tasks, st, out):
    for t in tasks or []:
        if not isinstance(t, dict): continue
        ty = t.get('$type', '')
        if ty.endswith('WaitAnimState') and t.get('AnimStateName', '').startswith('Skill01'):
            v = t.get('NormalizedTimeEnd', {}).get('FixedValue', {}).get('Value')
            if v is not None: st['clock'] = v; st['state'] = t['AnimStateName']
        elif ty.endswith('WaitSecond') or ty.endswith('WaitTime'):
            st['extra_wait'] = st.get('extra_wait', 0) + 1
        elif ty.endswith('DamageByAttackProperty') or ty.endswith('DamageByAttackPropertyWithHitSplit') or 'Damage' in ty and 'Attack' in ty:
            ap = t.get('AttackProperty', {}) or {}
            out['hits'].append((st.get('clock'), ap.get('HitAnimation'), (ap.get('DamageType') or {}).get('DamageType')))
        elif ty.endswith('SkillPerformFinish'):
            out['perform_finish'].append(st.get('clock'))
        elif ty.endswith('TriggerEffect') and t.get('EffectPath'):
            out['effects'].append((st.get('clock'), t['EffectPath'].split('/')[-1]))
        elif ty.endswith('TriggerAnimState'):
            out['states'].append(t.get('AnimStateName'))
        for k, v in t.items():
            if isinstance(v, list) and v and isinstance(v[0], dict):
                walk(v, st, out)
            elif isinstance(v, dict):
                for kk, vv in v.items():
                    if isinstance(vv, list) and vv and isinstance(vv[0], dict): walk(vv, st, out)
rows = {}
for f in sorted(glob.glob(sys.argv[1] + '/*_Ability.json')):
    name = os.path.basename(f).replace('Avatar_', '').replace('_00_Ability.json', '')
    try: d = json.load(open(f))
    except Exception: continue
    out = {'hits': [], 'perform_finish': [], 'effects': [], 'states': [], 'abilities': []}
    for ab in d.get('AbilityList', []):
        n = ab.get('Name', '')
        if re.search(r'_Skill01(_|$)', n) and 'Camera' not in n:
            out['abilities'].append(n)
            st = {'clock': 0.0}
            walk(ab.get('OnStart', []), st, out)
    if out['abilities']: rows[name] = out
json.dump(rows, open(sys.argv[2], 'w'), indent=1)
for n, o in rows.items():
    hs = sorted(set((h[0] if h[0] is not None else -1) for h in o['hits']))
    print(f"{n:16} hits {len(o['hits']):2} at {hs}  finish {sorted(set(x for x in o['perform_finish'] if x is not None))}  states {sorted(set(str(x) for x in o['states']))}")
