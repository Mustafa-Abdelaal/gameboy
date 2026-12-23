"""Clip lengths and root motion from PGR CN 4.9 data (alt3ri/PGR_Data, npcanimationmotion).
TotalFrame is in 20-per-second logic frames."""
import json, glob, os, re, statistics as st, collections, sys
D = '/home/claude/alt3ri/pgr_data/ZH/bytes/share/fight/npc/npcanimationmotion'
rows = {}
for f in glob.glob(D + '/*.json'):
    for r in json.load(open(f)):
        rows.setdefault((r['Role'], r['Animation']), r)
def base(role):  # playable base models only: R<n><Name>Md0100<n>1 without Level suffix
    return re.fullmatch(r'R\d[A-Za-z]+Md0100[1-3]1', role) is not None
groups = collections.defaultdict(list)
roles = set()
for (role, anim), r in rows.items():
    kind = 'player' if base(role) else ('enemy' if re.match(r'M[oeb]\d', role) else None)
    if not kind: continue
    if kind == 'player': roles.add(role)
    groups[(kind, anim)].append((r['TotalFrame'], role, r))
def q(v):
    v = sorted(v); n = len(v)
    return v[n//4], st.median(v), v[(3*n)//4]
print('playable base models:', len(roles))
for kind in ('player', 'enemy'):
    for anim in ['Stand1','Stand2','Standchange','Born','Win','Death','Attack01','Attack02','Attack03','Attack04','Attack05','Move1','Move2','Hit1','Hit2','Hit3','Hit4','Behitfly','Hitdown','Falldown','Standup','Stun','Run','Walk','RunStart','Stop']:
        L = groups.get((kind, anim))
        if not L or len(L) < 5: continue
        fr = [x[0] for x in L if x[0] is not None]
        if len(fr) < 5: continue
        a, m, b = q(fr)
        # root displacement (z end) when present
        zs = []
        for _, role, r in L:
            if r['OffsetZ']:
                z = json.loads(r['OffsetZ']); zs.append(z[-1])
        zq = q(zs) if len(zs) >= 5 else None
        print(f"{kind:6} {anim:11} n={len(L):4} frames20 q1/med/q3={a}/{m}/{b}  sec_med={m/20:.2f}  60fps_med={m*3:.0f}  rootZ={tuple(round(x,2) for x in zq) if zq else '-'}")
