import sys; sys.path.insert(0,"/home/user/e05")
from common import *
UPPER=['Spine','Chest','UpperChest','Neck','Head','LeftShoulder','RightShoulder','LeftUpperArm','RightUpperArm','LeftLowerArm','RightLowerArm','LeftHand','RightHand']
LOWER=['Hips','LeftUpperLeg','RightUpperLeg','LeftLowerLeg','RightLowerLeg','LeftFoot','RightFoot','LeftToes','RightToes']
def qpow(q,k):
    v=fk.qlog(q)*k; a=np.linalg.norm(v)
    return np.array([0,0,0,1.0]) if a<1e-12 else np.concatenate([np.sin(a/2)*v/a,[np.cos(a/2)]])
def amplify(rot,bones,k,ref):
    r2=dict(rot)
    for b in bones:
        if b not in rot: continue
        q0=rot[b][ref]
        r2[b]=np.array([fk.qmul(q0,qpow(fk.qmul(fk.qinv(q0),q),k)) for q in rot[b]])
    return r2
def gauss(x,s):
    r=int(3*s); t=np.arange(-r,r+1); w=np.exp(-t*t/(2*s*s)); w/=w.sum()
    xp=np.pad(x,((r,r),(0,0)),mode='edge'); return np.array([ (w[:,None]*xp[i:i+2*r+1]).sum(0) for i in range(len(x))])
def snapfilter(rot,bones,k,s=6):
    r2=dict(rot)
    for b in bones:
        if b not in rot: continue
        q=rot[b]; q0=q[0]
        v=np.array([fk.qlog(fk.qmul(fk.qinv(q0),x)) for x in q])
        v2=v+k*(v-gauss(v,s))
        r2[b]=np.array([fk.qmul(q0,qpow_vec(x)) for x in v2])
    return r2
def qpow_vec(v):
    a=np.linalg.norm(v)
    return np.array([0,0,0,1.0]) if a<1e-12 else np.concatenate([np.sin(a/2)*v/a,[np.cos(a/2)]])
def hinge(ch,rot,b):
    v=np.array([fk.qlog(fk.qmul(fk.qinv(ch.rest_rot.get(b,np.array([0,0,0,1.0]))),x)) for x in rot[b]])
    u,s,vt=np.linalg.svd(v-v.mean(0)); ax=vt[0]; bend=np.degrees(v@ax)
    if np.median(bend)<0: bend=-bend
    return bend
def metrics(ch,rot,pos,n,base=None):
    G,P=ch.fk(rot,pos,n,bones=['LeftFoot','RightFoot','LeftHand','RightHand','Hips'])
    m={}
    m['floor']=min(P['LeftFoot'][:,1].min(),P['RightFoot'][:,1].min())
    turn=np.zeros(n)
    for b in UPPER+LOWER:
        if b in rot: turn=np.maximum(turn,[0]+[fk.qangle(rot[b][i],rot[b][i-1]) for i in range(1,n)])
    m['turn']=turn.max()
    m['bend']={b:hinge(ch,rot,b) for b in ['LeftLowerArm','RightLowerArm','LeftLowerLeg','RightLowerLeg'] if b in rot}
    m['P']=P
    return m
print('hero  variant      k   feet-floor-change(cm)  foot-slide-on-planted(cm)  biggest-turn(x base)  elbow/knee past straight(frames, deg)')
for c in HEROES:
    ch=char(c); rot,pos,n=ch.sample('Ani_Skill01'); b=metrics(ch,rot,pos,n)
    # planted frames per foot in base
    plant={f:np.concatenate([[False],np.linalg.norm(np.diff(b['P'][f],axis=0),axis=1)<0.003]) for f in ['LeftFoot','RightFoot']}
    for var,bones in [('upper',UPPER),('noelb',[x for x in UPPER if 'Lower' not in x and 'Hand' not in x]),('whole',UPPER+LOWER)]:
        for k in [1.15,1.25,1.5]:
            r2=amplify(rot,bones,k,0); m=metrics(ch,r2,pos,n)
            slide=max(np.linalg.norm(m['P'][f][plant[f]]-b['P'][f][plant[f]],axis=1).max() if plant[f].any() else 0 for f in plant)
            hyper=[]
            for j in m['bend']:
                lo0=b['bend'][j].min(); x=m['bend'][j]
                bad=(x< min(lo0,0)-5)
                if bad.any(): hyper.append(f"{j} {bad.sum()}f {x.min()-min(lo0,0):.0f}")
            print(f"{c:9} {var:6} {k:4}  {100*(m['floor']-b['floor']):6.1f}  {100*slide:6.1f}  {m['turn']/b['turn']:4.2f}  {'; '.join(hyper) or '-'}")
    for k in [0.5,1.0]:
        r2=snapfilter(rot,UPPER,k); m=metrics(ch,r2,pos,n)
        print(f"{c:9} snap-up {k:4}  {100*(m['floor']-b['floor']):6.1f}  -  {m['turn']/b['turn']:4.2f}")
