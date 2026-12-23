"""Summarise Star Rail face events in TurnBasedGameData anim-event files.
python3 -I tbgd_face_events.py <tbgd_root>   (reads Config/ConfigAnimEvents/Avatar/Designer*/ only, as data)"""
import json, os, sys, collections, re
root = sys.argv[1]
TYPES = re.compile(r'RPG\.GameCore\.(EnableAutoBlink|EnableEmotion|HeadLookAt|ResetHeadLookAt|CharacterDisableLookAt|ReplaceCharacterEmotion)$')
per_state = collections.Counter(); per_char = collections.defaultdict(set); examples = {}
enable_vals = collections.Counter()
def walk(o, cb, ctx):
    if isinstance(o, dict):
        t = o.get('$type', '')
        m = TYPES.search(t) if isinstance(t, str) else None
        if m: cb(m.group(1), o, ctx)
        for v in o.values(): walk(v, cb, ctx)
    elif isinstance(o, list):
        for v in o: walk(v, cb, ctx)
for sub in ('Designer', 'DesignerBaked'):
    d = os.path.join(root, 'Config/ConfigAnimEvents/Avatar', sub)
    for f in sorted(os.listdir(d)):
        if not f.endswith('.json') or f.endswith('.layout.json'): continue
        ch = re.sub(r'^Avatar_|_Designer.*$', '', f)
        j = json.load(open(os.path.join(d, f)))
        groups = []
        for g in j.get('AnimatorStateGroupEvents', []) or []:
            groups.append(([s.get('Name') for s in g.get('States', [])], g))
        for s in j.get('AnimatorStateEvents', []) or []:
            groups.append(([s.get('StateName') or s.get('Name')], s))
        for states, g in groups:
            for phase in ('OnEnter', 'OnExit', 'Events', 'OnUpdate'):
                if phase not in g: continue
                def cb(kind, o, ctx):
                    en = o.get('Enable', False)
                    enable_vals[(kind, phase, en)] += 1
                    for st in states:
                        key = (kind, phase, 'on' if en else 'off', re.sub(r'\d+$', '#', str(st)))
                        per_state[key] += 1; per_char[key].add(ch)
                        examples.setdefault(kind, (f, phase, json.dumps(o)[:300]))
                walk(g[phase], cb, None)
print('Enable values by kind/phase:', dict(enable_vals))
print('\nkind | phase | value | state name (digits as #) | entries | characters')
for k, v in sorted(per_state.items(), key=lambda x: (-len(per_char[x[0]]), x[0])):
    if len(per_char[k]) >= 2 or k[0] not in ('EnableAutoBlink','EnableEmotion'):
        print(' | '.join(map(str, k)), '|', v, '|', len(per_char[k]))
print('\nExamples:')
for k, e in examples.items(): print(k, e)
