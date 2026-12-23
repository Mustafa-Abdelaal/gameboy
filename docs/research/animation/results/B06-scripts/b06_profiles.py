"""Root-motion timing: where in a clip the travel happens (20 logic frames per second)."""
import json, glob, re, statistics as st, collections
D = '/home/claude/alt3ri/pgr_data/ZH/bytes/share/fight/npc/npcanimationmotion'
rows = {}
for f in glob.glob(D + '/*.json'):
    for r in json.load(open(f)):
        if r['OffsetZ']: rows.setdefault((r['Role'], r['Animation']), json.loads(r['OffsetZ']))
def kind(role):
    if re.fullmatch(r'R\d[A-Za-z]+Md0100[1-3]1', role): return 'player'
    if re.match(r'M[oeb]\d', role): return 'enemy'
def frame_reach(z, frac):
    tot = z[-1]
    if abs(tot) < 0.15: return None
    peak = max(z, key=abs) if tot*max(z,key=abs) > 0 else tot
    for i, v in enumerate(z):
        if abs(v) >= abs(tot) * frac: return i
for k_, anim in [('enemy','Hit1'),('enemy','Hit3'),('player','Hit1'),('player','Hit3'),('player','Move1'),('player','Move2'),('player','Hitdown'),('enemy','Hitdown')]:
    r50=[];r90=[]
    for (role,a),z in rows.items():
        if a!=anim or kind(role)!=k_: continue
        a50=frame_reach(z,.5); a90=frame_reach(z,.9)
        if a50 is not None: r50.append(a50); r90.append(a90)
    if r50: print(k_,anim,'n',len(r50),'50% travel at frame',st.median(r50),'90% at',st.median(r90), '(20fps)')
