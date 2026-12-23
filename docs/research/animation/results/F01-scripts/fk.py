"""Forward kinematics for the project's imported clips, without Godot (own code, A06 research).
Skeleton: glb joint world positions (global rest origins), Godot RESET clip (rest local rotations), bone map from the .import file."""
import sys, os, re, json, struct, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import anims, glbskel
REPO=os.environ.get('GAMEBOY_REPO','/home/claude/gameboy')
FPS=60.0

def qmul(a,b):
    x1,y1,z1,w1=a; x2,y2,z2,w2=b
    return np.array([w1*x2+x1*w2+y1*z2-z1*y2, w1*y2-x1*z2+y1*w2+z1*x2, w1*z2+x1*y2-y1*x2+z1*w2, w1*w2-x1*x2-y1*y2-z1*z2])
def qinv(q): return np.array([-q[0],-q[1],-q[2],q[3]])
def qrot(q,v): return glbskel.qmat(q)@v
def qlog(q):
    q=q/np.linalg.norm(q)
    if q[3]<0: q=-q
    s=np.linalg.norm(q[:3]); a=2*np.arctan2(s,q[3])
    return np.zeros(3) if s<1e-12 else q[:3]/s*a
def qangle(a,b):
    d=abs(float(np.dot(a,b))/ (np.linalg.norm(a)*np.linalg.norm(b)))
    return np.degrees(2*np.arccos(min(1.0,d)))
def slerp(a,b,u):
    if np.dot(a,b)<0: b=-b
    d=np.dot(a,b)
    if d>0.9995: q=a+(b-a)*u; return q/np.linalg.norm(q)
    th=np.arccos(d); return (np.sin((1-u)*th)*a+np.sin(u*th)*b)/np.sin(th)
def euler_yxz(deg):
    x,y,z=np.radians(deg)
    qx=np.array([np.sin(x/2),0,0,np.cos(x/2)]); qy=np.array([0,np.sin(y/2),0,np.cos(y/2)]); qz=np.array([0,0,np.sin(z/2),np.cos(z/2)])
    return qmul(qmul(qy,qx),qz)

def bonemap(cid):
    txt=open(f'{REPO}/assets/characters/{cid}/{cid}.glb.import').read()
    m={}
    for h,o in re.findall(r'"bone_map/(\w+)": &"([^"]*)"',txt):
        if o: m[o]=h
    return m

class Char:
    def __init__(s,cid):
        s.cid=cid
        joints,_=glbskel.load(f'{REPO}/assets/characters/{cid}/{cid}.glb')
        bm=bonemap(cid)
        ren=lambda n: bm.get(n,n) if n is not None else None
        s.parent={ren(n):ren(v['parent']) for n,v in joints.items()}
        names=set(s.parent)
        for k in list(s.parent):
            if s.parent[k] not in names: s.parent[k]=None
        s.gpos={ren(n):v['world'][:3,3] for n,v in joints.items()}
        rp=f'{REPO}/assets/characters/{cid}/{cid}_reset.res'
        s.rest_rot={}; s.rest_pos_track={}
        if not os.path.exists(rp):
            # no RESET clip saved: use the glb's own rest rotations (C02 change)
            for n,v in joints.items():
                M=v['local'][:3,:3]; M=M/np.linalg.norm(M,axis=0)
                w=np.sqrt(max(1e-12,1+M[0,0]+M[1,1]+M[2,2]))/2
                s.rest_rot[ren(n)]=np.array([(M[2,1]-M[1,2])/(4*w),(M[0,2]-M[2,0])/(4*w),(M[1,0]-M[0,1])/(4*w),w])
        reset={'tracks':[]} if not os.path.exists(rp) else anims.library(rp)['RESET']
        for t in reset['tracks']:
            b=t['path'].split(':')[-1]; k=t['keys']
            if t['type']=='rotation_3d': s.rest_rot[b]=np.array(k[2:6])
            elif t['type']=='position_3d': s.rest_pos_track[b]=np.array(k[2:5])
        # order bones parent first
        order=[]; seen=set()
        def visit(b):
            if b in seen: return
            p=s.parent.get(b)
            if p: visit(p)
            seen.add(b); order.append(b)
        for b in s.parent: visit(b)
        s.order=order
        # global rest rotations, local rest origins
        s.grest={}; s.lpos={}
        for b in order:
            p=s.parent[b]; r=s.rest_rot.get(b,np.array([0,0,0,1.0]))
            if p is None:
                s.grest[b]=r; s.lpos[b]=s.gpos[b].copy()
            else:
                s.grest[b]=qmul(s.grest[p],r)
                s.lpos[b]=qrot(qinv(s.grest[p]), s.gpos[b]-s.gpos[p])
        for b,v in s.rest_pos_track.items(): s.lpos[b]=v
        lib=f'{REPO}/assets/characters/{cid}/{cid}_'+os.environ.get('C02_LIB','imported')+'.res'
        s.clips=anims.library(lib) if os.path.exists(lib) else {}
    def sample(s,clip):
        """returns dict bone -> (n,4) local quats, hips local positions (n,3), n frames at 60 fps"""
        a=s.clips[clip]; n=int(round(a['length']*FPS))+1
        times=np.arange(n)/FPS; rot={}; pos={}
        for t in a['tracks']:
            b=t['path'].split(':')[-1]; k=np.array(t['keys'])
            if t['type']=='rotation_3d': w=6
            elif t['type']=='position_3d': w=5
            else: continue
            k=k.reshape(-1,w); kt=k[:,0]; kv=k[:,2:]
            out=np.zeros((n,w-2))
            for i,tt in enumerate(times):
                j=np.searchsorted(kt,tt,side='right')-1
                if j<0: out[i]=kv[0]
                elif j>=len(kt)-1: out[i]=kv[-1]
                else:
                    u=(tt-kt[j])/(kt[j+1]-kt[j])
                    out[i]=slerp(kv[j],kv[j+1],u) if w==6 else kv[j]+(kv[j+1]-kv[j])*u
            (rot if w==6 else pos)[b]=out
        return rot,pos,n
    def fk(s,rot,pos,n,bones=None):
        """global positions and rotations for every bone (or the ancestors of `bones`), per frame"""
        need=s.order
        if bones:
            keep=set()
            for b in bones:
                while b: keep.add(b); b=s.parent[b]
            need=[b for b in s.order if b in keep]
        G={}; P={}
        for b in need:
            p=s.parent[b]
            lr=rot[b] if b in rot else np.tile(s.rest_rot.get(b,np.array([0,0,0,1.0])),(n,1))
            lp=pos[b] if b in pos else np.tile(s.lpos[b],(n,1))
            if p is None: G[b]=lr; P[b]=lp
            else:
                G[b]=np.array([qmul(G[p][i],lr[i]) for i in range(n)])
                P[b]=P[p]+np.array([qrot(G[p][i],lp[i]) for i in range(n)])
        return G,P
