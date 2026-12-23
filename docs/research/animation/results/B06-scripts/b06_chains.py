"""Per basic attack of each playable model in PGR 2020 data: hit frame, commit/recovery,
hit stop, target shake, reaction type, root motion. 20 logic frames per second."""
import sys, json, re, collections, statistics as st
sys.path.insert(0, '/home/user/b06/scripts')
from pgrtab import *
rows = json.load(open('/home/user/b06/attacks2020.json'))
magic = {}
for r in load_dir('magic/magic'):
    magic.setdefault(r['Id'], (r['Name'], r.get('Level[1]', '')))
bh = by_id(load_dir('npc/npcbehitstate'))
motion = {}
for r in load_dir('npc/npcanimationmotion'):
    motion[(r['Role'], r['Animation'])] = [float(v) for v in arr(r, 'OffsetZ')]
HT = {'1':'light-left','2':'light-right','3':'knock-up','4':'knock-down','5':'heavy-left','6':'heavy-right','7':'suppress'}
out = []
for r in rows:
    if r['stype'] != '1' or not re.fullmatch(r'Attack0\d', r['anim']):
        continue
    dmg = [h for h in r['hits'] if 'missile' in h and any(magic.get(m, ('',))[0] == 'Damage' for m in h['magics'])]
    if not dmg:
        continue
    first = min(h['frame'] for h in dmg); last = max(h['frame'] for h in dmg)
    stops = []
    for h in dmg:
        for m in h['magics']:
            mg = magic.get(m)
            if mg and mg[0] == 'ChangeTimeScale':
                p = mg[1].split('|'); stops.append((float(p[0]), int(p[1])))
        if h['sth'] == '1':
            stops.append((float(h['ts'] or 0), int(h['tsd'] or 0)))
    types = [HT.get(bh[h['behit']]['Type'], '?') for h in dmg if h['behit'] in bh]
    shake = [(float(h['shd'] or 0), float(h['shi'] or 0), h['shdir']) for h in dmg]
    mo = motion.get((r['model'], r['anim'])) or []
    steps = [mo[i+1]-mo[i] for i in range(len(mo)-1)]
    fast = [i for i, s in enumerate(steps) if s > 0.1]
    out.append(dict(model=r['model'], anim=r['anim'], sid=r['sid'], first=first, last=last, nhits=len(dmg),
        cast=float(r['cast']), after=float(r['after']), frames=r['frames'], stops=stops, types=types,
        shake=shake, root=(mo[-1] if mo else None), move_frames=(fast[0], fast[-1]+1) if fast else None,
        cam=[s for s in r['shakes']]))
json.dump(out, open('/home/user/b06/chains2020.json', 'w'), ensure_ascii=False, indent=0)
# dedupe same model+anim (alt skill ids reuse animations)
seen = {}
for o in out:
    seen.setdefault((o['model'], o['anim']), o)
by_model = collections.defaultdict(list)
for (m, a), o in sorted(seen.items()):
    by_model[m].append(o)
print('model anim hit1(20fps) lastHit nHits cast after clip(frames) stop types shake root moveFrames cam')
for m, L in by_model.items():
    for o in L:
        print(m[:22].ljust(22), o['anim'], o['first'], o['last'], o['nhits'], o['cast'], o['after'], o['frames'], o['stops'], o['types'],
              sorted(set((d, i) for d, i, _ in o['shake'])), o['root'] and round(o['root'], 2), o['move_frames'], [c[0] for c in o['cam']])
