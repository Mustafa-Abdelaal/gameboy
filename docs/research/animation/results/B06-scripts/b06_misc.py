"""Blend times (CN 4.9), camera shake clips (CN 4.9), and per-hit hit stop / camera shake / target shake (CN 2020).
Run after b06_attacks.py and b06_chains.py."""
import sys, json, glob, re, collections, statistics as st
sys.path.insert(0, '/home/user/b06/scripts')
from pgrtab import *
NEW = '/home/claude/alt3ri/pgr_data/ZH/bytes'
# 1. blend (crossfade) times into each kind of clip, playable base models
g = collections.defaultdict(collections.Counter)
for f in glob.glob(NEW + '/share/fight/npc/npcanimationtransition/R*.json'):
    if not re.fullmatch(r'R\d[A-Za-z]+Md0100[1-3]1\.json', f.split('/')[-1]): continue
    for r in json.load(open(f)):
        src = ('from ' + re.sub(r'\d+$', '', r['State'])) if r['State'] else 'from any'
        g[(src, re.sub(r'\d+$', '', r['Target'] or ''))][r['TransitionDuration']] += 1
print('== blend seconds (most common first)')
for k in sorted(g, key=lambda k: -sum(g[k].values()))[:16]:
    print(k, g[k].most_common(3))
# 2. camera shake clips
P = []; R = []; N = []
for f in glob.glob(NEW + '/client/camera/blendanimation/*.json'):
    for r in json.load(open(f)):
        rot = [abs(v) for k in ('RotationX', 'RotationY', 'RotationZ') for v in json.loads(r[k] or '[]')]
        pos = [abs(v) for k in ('PositionX', 'PositionY', 'PositionZ') for v in json.loads(r[k] or '[]')]
        R.append(max(rot or [0])); P.append(max(pos or [0])); N.append(len(json.loads(r['RotationX'] or '[]')))
R.sort()
print('== camera clips', len(R), 'peak rotation deg median', round(st.median(R), 2), 'q3', R[3 * len(R) // 4], 'max', R[-1],
      'max position', max(P), 'samples median', st.median(N))
# 3. per damaging basic hit: hit stop, camera shake, target shake
magic = {}
for r in load_dir('magic/magic'):
    magic.setdefault(r['Id'], (r['Name'], r.get('Level[1]', '')))
mis = by_id(load_dir('missile/missile'))
ch = json.load(open('/home/user/b06/chains2020.json'))
rows = {r['sid']: r for r in json.load(open('/home/user/b06/attacks2020.json'))}
seen = {}
for o in ch: seen.setdefault((o['model'], o['anim']), o)
tot = 0; kinds = collections.Counter(); per = collections.defaultdict(lambda: [0, 0, 0])
for (m, a), o in seen.items():
    for h in rows[o['sid']]['hits']:
        if 'missile' not in h: continue
        r = mis[h['missile']]
        allm = [v for k, v in r.items() if k.startswith('Magic') and v]
        if not any(magic.get(x, ('',))[0] == 'Damage' for x in arr(r, 'Magic')): continue
        tot += 1; per[m][0] += 1
        ks = {magic.get(x, ('',))[0] for x in allm}
        if ks & {'CameraNoise', 'ShakeCamera', 'ShakeAllCamera'}: kinds['camera shake'] += 1; per[m][1] += 1
        if 'ChangeTimeScale' in ks or r.get('ScaleTimeOnHit') == '1': kinds['hit stop'] += 1; per[m][2] += 1
print('== damaging basic hits', tot, dict(kinds))
for m, v in sorted(per.items()): print(m, 'hits', v[0], 'camera shake', v[1], 'hit stop', v[2])
