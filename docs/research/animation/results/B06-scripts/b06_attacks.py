"""Join PGR 2020 tables: player skills -> animation length, hit frames, hit stop, shake.
Frames are game logic frames at 20 per second (checked: Born 74 frames = 3.7 s)."""
import sys, json, collections, statistics as st
sys.path.insert(0, '/home/user/b06/scripts')
from pgrtab import *

npc = load_dir('npc/npc')
skills = by_id(load_dir('skill/skill'))
kfs = by_id(load_dir('skill/skillkeyframe'))
mis = by_id(load_dir('missile/missile'))
magic = {}
for r in load_dir('magic/magic'):
    magic.setdefault(r['Id'], (r['Name'], r.get('Level[1]', '')))
behit = by_id(load_dir('npc/npcbehitstate'))
motion = {}
for r in load_dir('npc/npcanimationmotion'):
    z = arr(r, 'OffsetZ')
    motion[(r['Role'], r['Animation'])] = [float(v) for v in z]

players = {}
for r in npc:
    m = r['ModelId']
    if m.startswith('R') and r['Type'] == '1' and m.endswith('Md010011'):
        players.setdefault(m, r)

def keys(sid):
    r = kfs.get(sid)
    if not r: return []
    out = []
    for k in arr(r, 'Key'):
        p = k.split('|')
        out.append((int(p[0]), p[1], p[2:]))
    return out

rows = []
for model, r in sorted(players.items()):
    sids = arr(r, 'SkillId')
    for sid in sids:
        s = skills.get(sid)
        if not s: continue
        anim = s['Animation']
        mo = motion.get((model, anim))
        nfr = len(mo) if mo else None
        ks = keys(sid)
        hits = []
        for fr, t, a in ks:
            if t == 'Cast':
                for mid in a:
                    m = mis.get(mid)
                    if not m: continue
                    hits.append(dict(frame=fr, missile=mid, ts=m.get('TimeScale',''), tsd=m.get('TimeScaleDuration',''),
                        sth=m.get('ScaleTimeOnHit',''), shd=m.get('HitShakeDuration',''), shi=m.get('HitShakeIntensity',''),
                        shdir=m.get('HitShakeDirection',''), behit=m.get('BeHitState',''), speed=m.get('Speed',''),
                        live=m.get('LiveTime',''), magics=arr(m,'Magic')))
            if t == 'Magic':
                mg = magic.get(a[0])
                if mg and mg[0] in ('ChangeTimeScale','ShakeCamera','DoMotionBlur','CameraNoise','ChangeModelScale','PlaySceneColorEffect','HideJoint'):
                    hits.append(dict(frame=fr, magic=a[0], mtype=mg[0], params=mg[1]))
        shakes = [(fr, a) for fr, t, a in ks if t in ('Shake','Noise')]
        moves = [(fr, a) for fr, t, a in ks if t == 'Move']
        rows.append(dict(model=model, name=r['Name'], sid=sid, sname=s['Name'], stype=s['SkillType'], anim=anim,
            cast=s['CastTime'], after=s['AfterTime'], frames=nfr, rootz=(mo[-1] if mo else None), hits=hits, shakes=shakes, moves=moves))
json.dump(rows, open('/home/user/b06/attacks2020.json','w'), ensure_ascii=False, indent=0)
print(len(players), 'players;', len(rows), 'skills')
for m in sorted(players): print(m, players[m]['Name'])
