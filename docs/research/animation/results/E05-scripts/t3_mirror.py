import sys; sys.path.insert(0,"/home/user/e05")
from common import *
M=np.diag([-1.0,1,1])
def qref(q): return np.array([q[0],-q[1],-q[2],q[3]])
def opp(b):
    if b.startswith('Left'): return 'Right'+b[4:]
    if b.startswith('Right'): return 'Left'+b[5:]
    return b
BODY=['Hips','Spine','Chest','UpperChest','Neck','Head','LeftShoulder','RightShoulder','LeftUpperArm','RightUpperArm','LeftLowerArm','RightLowerArm','LeftHand','RightHand','LeftUpperLeg','RightUpperLeg','LeftLowerLeg','RightLowerLeg','LeftFoot','RightFoot']
def mirror_naive(ch,rot,pos,n):
    r2={opp(b):np.array([qref(q) for q in v]) for b,v in rot.items()}
    p2={opp(b):v*np.array([-1,1,1]) for b,v in pos.items()}
    return r2,p2
def mirror_world(ch,rot,pos,n):
    G,_=ch.fk(rot,pos,n)
    Gm={}
    for b in ch.order:
        o=opp(b)
        if b not in G or o not in ch.grest: continue
        d=[fk.qmul(G[b][i],fk.qinv(ch.grest[b])) for i in range(n)]
        Gm[o]=np.array([fk.qmul(qref(x),ch.grest[o]) for x in d])
    r2={}
    for b in ch.order:
        if b not in Gm: continue
        p=ch.parent[b]
        if p is None or p not in Gm: r2[b]=Gm[b]
        else: r2[b]=np.array([fk.qmul(fk.qinv(Gm[p][i]),Gm[b][i]) for i in range(n)])
    p2={opp(b):v*np.array([-1,1,1]) for b,v in pos.items()}
    return r2,p2
def err(ch,rot,pos,r2,p2,n):
    _,P=ch.fk(rot,pos,n,bones=BODY); _,P2=ch.fk(r2,p2,n,bones=BODY)
    e=[]
    for b in BODY:
        if b in P and opp(b) in P2: e.append(np.linalg.norm(P2[opp(b)]-P[b]@M.T,axis=1))
    e=np.array(e); return np.median(e.max(axis=0)), e.max()
for c in HEROES:
    ch=char(c)
    asym=max(np.linalg.norm(ch.gpos[b]-M@ch.gpos[opp(b)]) for b in BODY if b.startswith('Left') and b in ch.gpos and opp(b) in ch.gpos)
    # rest-frame asymmetry of local rest rotations
    ra=max(fk.qangle(ch.grest[b],qref(ch.grest[opp(b)])) for b in BODY if b.startswith('Left') and b in ch.grest)
    rot,pos,n=ch.sample('Ani_Skill01')
    a=err(ch,rot,pos,*mirror_naive(ch,rot,pos,n),n); w=err(ch,rot,pos,*mirror_world(ch,rot,pos,n),n)
    print(f"{c:10} rest pos asym {100*asym:5.1f} cm  rest axis asym {ra:6.1f} deg | naive swap: median-frame worst {100*a[0]:6.1f} cm, worst {100*a[1]:6.1f} cm | world mirror: {100*w[0]:5.1f} / {100*w[1]:5.1f} cm")
