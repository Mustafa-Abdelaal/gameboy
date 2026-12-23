"""D05: join Star Rail's anim-event effect triggers (Config/ConfigAnimEvents/*/Effect) with the
damage steps of the same animator state (Config/ConfigAbility/*). Reads data only; prints tables.
Usage: python3 -I tbgd_d05.py <tbgd_root> <out.json>"""
import json, glob, os, re, sys, collections
root = sys.argv[1]

def walk(tasks, st, out, state_re):
    for t in tasks or []:
        if not isinstance(t, dict):
            continue
        ty = t.get('$type', '')
        if ty.endswith('WaitAnimState') and re.match(state_re, t.get('AnimStateName', '') or ''):
            v = (t.get('NormalizedTimeEnd') or {}).get('FixedValue', {}).get('Value')
            if v is not None:
                st['clock'] = v
                st['state'] = t['AnimStateName']
        elif ('Damage' in ty and 'Attack' in ty):
            ap = t.get('AttackProperty') or {}
            out['hits'].append((st.get('state'), st.get('clock')))
            out['hitprops'].append({'state': st.get('state'), 't': st.get('clock'), 'hit_effect': (ap.get('HitEffect') or '').split('/')[-1],
                'height': ap.get('HitEffectHeight'), 'slow': ap.get('HitTimeSlowType'), 'ang_h': ap.get('HitAngleHorizontal'),
                'ang_v': ap.get('HitAngleVertical'), 'anim': ap.get('HitAnimation'), 'split': ((ap.get('HitSplitRatio') or {}).get('FixedValue') or {}).get('Value')})
        elif ty.endswith('TriggerEffect') and t.get('EffectPath'):
            out['abil_fx'].append((st.get('state'), st.get('clock'), t['EffectPath'].split('/')[-1]))
        elif ty.endswith('TriggerHitEffect') or 'HitEffect' in ty:
            out['hitfx_tasks'].append((st.get('state'), st.get('clock'), ty))
        for k, v in t.items():
            if isinstance(v, list) and v and isinstance(v[0], dict):
                walk(v, st, out, state_re)
            elif isinstance(v, dict):
                for kk, vv in v.items():
                    if isinstance(vv, list) and vv and isinstance(vv[0], dict):
                        walk(vv, st, out, state_re)

def ability_hits(path, skill):
    try:
        d = json.load(open(path))
    except Exception:
        return None
    out = {'hits': [], 'abil_fx': [], 'hitfx_tasks': [], 'hitprops': []}
    found = False
    for ab in d.get('AbilityList', []):
        n = ab.get('Name', '')
        if re.search(r'_%s(_|$)' % skill, n) and 'Camera' not in n and 'Maze' not in n:
            found = True
            st = {'clock': 0.0, 'state': None}
            walk(ab.get('OnStart', []), st, out, skill)
    return out if found else None

CATS = [('trail', r'trail|tail|dg|daoguang|swing|slash|blade|sword'), ('dust', r'smoke|dust|ground|floor|land'),
        ('weapon', r'weapon'), ('hit', r'hit'), ('wind', r'wind|wave|ring|shock'), ('spark', r'spark|star|shine|flash|light|glow'),
        ('fire', r'fire|flame'), ('start', r'start|attack|cast|charge|ready|body')]
def cat(name):
    toks = [t for t in re.split(r'[_\d]+', name.lower()) if t]
    tail = ' '.join(toks[toks.index('skill') + 1:] if 'skill' in toks else toks)
    for c, rx in CATS:
        if re.search(r'\b(' + rx + r')\b', tail):
            return c
    return 'other'

def anim_fx(path, skill):
    try:
        d = json.load(open(path))
    except Exception:
        return []
    ev = []
    for s in d.get('AnimatorStateEvents', []):
        stn = s.get('AnimatorStateName', '') or ''
        if not re.fullmatch(skill + r'(_\w+)?', stn):
            continue
        for e in s.get('EventList', []):
            ty = e.get('$type', '').split('.')[-1]
            p = e.get('EffectPath') or ''
            nm = p.split('/')[-1].replace('.prefab', '')
            ev.append({'state': stn, 't': round(s.get('NormalizedTime', 0.0) or 0.0, 4), 'type': ty, 'fx': nm,
                       'attach': e.get('AttachPoint'), 'target': (e.get('TargetType') or {}).get('Alias'),
                       'cat': cat(nm.split('_00_')[-1] if '_00_' in nm else nm)})
    return sorted(ev, key=lambda x: x['t'])

rows = {}
for kind, abil_glob, fx_dir in [('Avatar', 'Config/ConfigAbility/Avatar/Avatar_*_00_Ability.json', 'Config/ConfigAnimEvents/Avatar/Effect'),
                                ('Monster', 'Config/ConfigAbility/Monster/Monster_*_Ability.json', 'Config/ConfigAnimEvents/Monster/Effect')]:
    for f in sorted(glob.glob(os.path.join(root, abil_glob))):
        if f.endswith('.layout.json'):
            continue
        base = os.path.basename(f).replace('_Ability.json', '')
        # effect file: Avatar_X_00_Effect_AnimEvent.json ; Monster_X_00_Effect_AnimEvent.json
        fxf = os.path.join(root, fx_dir, base + '_Effect_AnimEvent.json')
        if not os.path.exists(fxf):
            continue
        for skill in ['Skill01', 'Skill02']:
            h = ability_hits(f, skill)
            if not h:
                continue
            hits = sorted(c for s, c in h['hits'] if c is not None and s and s.startswith(skill))
            if not hits:
                continue
            fx = anim_fx(fxf, skill)
            rows[f'{kind}:{base}:{skill}'] = {'hits': hits, 'hitprops': [x for x in h['hitprops'] if x['state'] and x['state'].startswith(skill)], 'anim_fx': fx, 'abil_fx': h['abil_fx'], 'hitfx_tasks': h['hitfx_tasks']}
json.dump(rows, open(sys.argv[2], 'w'), indent=1)
print('rows', len(rows), collections.Counter(k.split(':')[0] + ':' + k.split(':')[2] for k in rows))
