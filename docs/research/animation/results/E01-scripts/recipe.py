"""Re-implementation (Python) of the recipe maths in tools/anim/pose_lib.gd for the upper body:
eased per-key interpolation of each channel's x, y, z degrees, then the solve() chain. Legs, fingers
and hand IK are left out (they do not move the hand path). Own code for A06 tests."""
import sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import fk
from fk import qmul, qinv, qrot
REPO=fk.REPO
EASE_POWER=3.0; SNAP_POWER=6.0; OVER_BACK=1.70158; REF_HIPS=1.1454; DROP=np.radians(37.4)
def ease(name,u):
    if name=='linear': return u
    if name=='in': return u**EASE_POWER
    if name=='out': return 1-(1-u)**EASE_POWER
    if name=='snap': return 1-(1-u)**SNAP_POWER
    if name=='over':
        v=u-1; return 1+(OVER_BACK+1)*v**3+OVER_BACK*v**2
    if name=='hold': return 0.0 if u<1 else 1.0
    return u*u*(3-2*u)
def euler_quat(v):
    x,y,z=np.radians(v)
    qx=np.array([np.sin(x/2),0,0,np.cos(x/2)]); qy=np.array([0,np.sin(y/2),0,np.cos(y/2)]); qz=np.array([0,0,np.sin(z/2),np.cos(z/2)])
    return qmul(qmul(qx,qy),qz)
def qfromto(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); c=np.cross(a,b); d=np.dot(a,b)
    q=np.array([c[0],c[1],c[2],1+d]); return q/np.linalg.norm(q)
CENTER=['Hips','Spine','Chest','UpperChest','Neck','Head']
SIDE=['Shoulder','UpperArm','LowerArm','Hand']
def channel_for(h):
    if h in CENTER: return h
    for s,p in (('Left','L_'),('Right','R_')):
        if h.startswith(s) and h[len(s):] in SIDE: return p+h[len(s):]
    return ''
class Rig:
    def __init__(s,cid):
        s.c=fk.Char(cid); c=s.c
        s.bones=[b for b in c.order]
        s.pos_scale=c.gpos['Hips'][1]/REF_HIPS
        corr={b:np.array([0,0,0,1.0]) for b in s.bones}
        for side,sg in (('Left',1),('Right',-1)):
            up,lo=side+'UpperArm',side+'LowerArm'
            d=c.gpos[lo]-c.gpos[up]; d/=np.linalg.norm(d)
            tgt=np.array([sg*np.cos(DROP),-np.sin(DROP),0])
            ang=np.degrees(np.arccos(np.clip(np.dot(d,tgt),-1,1)))
            if ang>6:
                cq=qfromto(d,tgt)
                for b in s.bones:
                    x=b
                    while x:
                        if x==up: corr[b]=cq; break
                        x=c.parent[x]
        s.eff={b:qmul(corr[b],c.grest[b]) for b in s.bones}
    def solve(s,pose,need):
        c=s.c; G={}; P={}
        for b in need:
            p=c.parent[b]
            key=channel_for(b)
            d=fk.euler_yxz([0,0,0]) if not key else euler_quat(pose.get(key,[0,0,0]))
            ep=np.array([0,0,0,1.0]) if p is None else s.eff[p]
            lq=qmul(qmul(qinv(ep),d),s.eff[b])
            origin=c.lpos[b]
            if b=='Hips': origin=c.lpos['Hips']+np.array(pose.get('Hips_pos',[0,0,0]))*s.pos_scale
            if p is None: G[b]=lq; P[b]=origin
            else: G[b]=qmul(G[p],lq); P[b]=P[p]+qrot(G[p],origin)
        return G,P
def load_stance(name):
    if not name or name=='none': return {}
    d=json.load(open(f'{REPO}/tools/anim/stances/{name}.json'))['pose']
    return {k:(v if isinstance(v,list) else [v,0,0]) for k,v in d.items()}
def build(recipe,rig,fps=60.0,interp='eased',bones=('RightHand','LeftHand','Head')):
    base=load_stance(recipe.get('base','stance_relaxed'))
    L=float(recipe['length']); keys=recipe['keys']; hold=recipe.get('hold_end',False)
    chans={}
    allch=set(base)|set(keys)
    for ch in allch:
        if ch.endswith('curl') or ch.endswith('FootPos') or ch.endswith('Foot') or ch.endswith('Toes'): continue
        bv=base.get(ch,[0,0,0]); lst=[]
        for k in keys.get(ch,[]):
            lst.append([float(k[0]),np.array(k[1:4],float),k[4] if len(k)>4 else 'inout'])
        if not lst: lst=[[0.0,np.array(bv,float),'inout']]
        if lst[0][0]>0: lst.insert(0,[0.0,np.array(bv,float),'inout'])
        if lst[-1][0]<L-1e-5: lst.append([L,lst[-1][1] if hold else np.array(bv,float),'inout'])
        chans[ch]=lst
    need=[]
    for b in bones:
        x=b
        while x: need.append(x); x=rig.c.parent[x]
    need=[b for b in rig.c.order if b in set(need)]
    n=int(round(L*fps))+1; out={b:[] for b in need}; outG={b:[] for b in need}
    for i in range(n):
        t=i/fps; pose={}
        for ch,lst in chans.items():
            if t<=lst[0][0]: pose[ch]=lst[0][1]; continue
            if t>=lst[-1][0]: pose[ch]=lst[-1][1]; continue
            j=max(k for k in range(len(lst)) if lst[k][0]<=t)
            a,b=lst[j],lst[j+1]; u=(t-a[0])/(b[0]-a[0])
            if interp=='eased': pose[ch]=a[1]+(b[1]-a[1])*ease(b[2],u)
            else:  # 'slerp': same ease, but turn along the shortest path between the two key rotations
                qa,qb=euler_quat(a[1]),euler_quat(b[1]); pose[ch]=('Q',fk.slerp(qa,qb,ease(b[2],u)))
        if interp!='eased':
            pose2={}
            for k,v in pose.items():
                pose2[k]=v
            G,P=solve_q(rig,pose2,need)
        else:
            G,P=rig.solve({k:list(v) for k,v in pose.items()},need)
        for b in need: out[b].append(P[b]); outG[b].append(G[b])
    return {b:np.array(v) for b,v in out.items()},{b:np.array(v) for b,v in outG.items()},n
def solve_q(rig,pose,need):
    c=rig.c; G={}; P={}
    for b in need:
        p=c.parent[b]; key=channel_for(b); v=pose.get(key)
        if v is None: d=np.array([0,0,0,1.0])
        elif isinstance(v,tuple): d=v[1]
        else: d=euler_quat(v)
        ep=np.array([0,0,0,1.0]) if p is None else rig.eff[p]
        lq=qmul(qmul(qinv(ep),d),rig.eff[b])
        origin=c.lpos[b]
        if b=='Hips':
            hp=pose.get('Hips_pos',[0,0,0]); origin=c.lpos['Hips']+np.array(hp if not isinstance(hp,tuple) else [0,0,0])*rig.pos_scale
        if p is None: G[b]=lq; P[b]=origin
        else: G[b]=qmul(G[p],lq); P[b]=P[p]+qrot(G[p],origin)
    return G,P
