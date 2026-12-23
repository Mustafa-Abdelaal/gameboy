"""Forward kinematics for imported Star Rail clips: world positions of key bones, 60 fps."""
import os as _os
_HERE=_os.path.dirname(_os.path.abspath(__file__))
_REPO=_os.environ.get('GAMEBOY_REPO', _os.path.abspath(_os.path.join(_HERE,'..','..','..','..','..')))

import sys, json, struct, re
import numpy as np
sys.path.insert(0, _HERE)
from rsrc import load

def qmul(a,b):
    ax,ay,az,aw=a; bx,by,bz,bw=b
    return np.array([aw*bx+ax*bw+ay*bz-az*by, aw*by-ax*bz+ay*bw+az*bx, aw*bz+ax*by-ay*bx+az*bw, aw*bw-ax*bx-ay*by-az*bz])
def qrot(q,v):
    x,y,z,w=q; u=np.array([x,y,z]); return v+2*np.cross(u,np.cross(u,v)+w*v)
def qinv(q): return np.array([-q[0],-q[1],-q[2],q[3]])
def qnorm(q): return q/np.linalg.norm(q)
def slerp(a,b,t):
    d=np.dot(a,b)
    if d<0: b=-b; d=-d
    if d>0.9995: return qnorm(a+(b-a)*t)
    th=np.arccos(d); return (np.sin((1-t)*th)*a+np.sin(t*th)*b)/np.sin(th)
def mat_to_q(m):
    t=np.trace(m)
    if t>0:
        s=np.sqrt(t+1)*2; return np.array([(m[2,1]-m[1,2])/s,(m[0,2]-m[2,0])/s,(m[1,0]-m[0,1])/s,0.25*s])
    i=np.argmax(np.diag(m))
    if i==0:
        s=np.sqrt(1+m[0,0]-m[1,1]-m[2,2])*2; return np.array([0.25*s,(m[0,1]+m[1,0])/s,(m[0,2]+m[2,0])/s,(m[2,1]-m[1,2])/s])
    if i==1:
        s=np.sqrt(1+m[1,1]-m[0,0]-m[2,2])*2; return np.array([(m[0,1]+m[1,0])/s,0.25*s,(m[1,2]+m[2,1])/s,(m[0,2]-m[2,0])/s])
    s=np.sqrt(1+m[2,2]-m[0,0]-m[1,1])*2; return np.array([(m[0,2]+m[2,0])/s,(m[1,2]+m[2,1])/s,0.25*s,(m[1,0]-m[0,1])/s])

class Char:
    def __init__(s, cid):
        base=_os.path.join(_REPO,'assets','characters',cid)+'/'
        imp=open(base+f'{cid}.glb.import').read()
        bmap={}
        for a,b in re.findall(r'"bone_map/(\w+)": &"([^"]+)"', imp): bmap[b]=a
        g=open(base+f'{cid}.glb','rb').read(); n=struct.unpack_from('<I',g,12)[0]; j=json.loads(g[20:20+n])
        nodes=j['nodes']; parent={}
        for i,nd in enumerate(nodes):
            for c in nd.get('children',[]): parent[c]=i
        skin=j['skins'][0]; joints=set(skin['joints'])
        def local_m(nd):
            M=np.eye(4)
            if 'matrix' in nd: return np.array(nd['matrix']).reshape(4,4).T
            t=np.array(nd.get('translation',[0,0,0])); r=nd.get('rotation',[0,0,0,1]); sc=np.array(nd.get('scale',[1,1,1]))
            R=np.eye(3); x,y,z,w=r
            R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
            M[:3,:3]=R*sc; M[:3,3]=t; return M
        gm={}
        def glob(i):
            if i in gm: return gm[i]
            m=local_m(nodes[i]); 
            if i in parent: m=glob(parent[i])@m
            gm[i]=m; return m
        s.name_of={}; s.parent={}; s.restpos={}
        for i in joints:
            nm=nodes[i].get('name'); nm=bmap.get(nm,nm); s.name_of[i]=nm
        for i in joints:
            nm=s.name_of[i]; p=parent.get(i)
            s.parent[nm]=s.name_of[p] if p in joints else None
            s.restpos[nm]=glob(i)[:3,3]
        # RESET rotations (local rest, in the clip's convention)
        _,_,res=load(base+f'{cid}_reset.res')
        p=[r for r in res if r[1]=='Animation'][0][2]
        s.restrot={}; s.restloc={}
        k=0
        while f'tracks/{k}/type' in p:
            bone=p[f'tracks/{k}/path'][1].split(':')[1]; keys=p[f'tracks/{k}/keys']
            if p[f'tracks/{k}/type']=='rotation_3d': s.restrot[bone]=qnorm(np.array(keys[2:6]))
            if p[f'tracks/{k}/type']=='position_3d': s.restloc[bone]=np.array(keys[2:5])
            k+=1
        # rest global rotations
        s.rg={}
        def rg(b):
            if b in s.rg: return s.rg[b]
            q=s.restrot.get(b,np.array([0,0,0,1.]))
            pb=s.parent.get(b)
            if pb: q=qmul(rg(pb),q)
            s.rg[b]=q; return q
        for b in s.parent: rg(b)
        # local offsets in parent's rest frame
        s.off={}
        for b,pb in s.parent.items():
            if pb is None: s.off[b]=None; continue
            s.off[b]=qrot(qinv(s.rg[pb]), s.restpos[b]-s.restpos[pb])
        # scale: hips rest height in glb vs RESET Hips position
        s.lib=load(base+f'{cid}_imported.res')
    def clip(s, name):
        _,_,res=s.lib; data=res[-1][2]['_data']; p=res[data[name][1]][2]
        L=p['length']; tr={}; k=0
        while f'tracks/{k}/type' in p:
            bone=p[f'tracks/{k}/path'][1].split(':')[1]; ty=p[f'tracks/{k}/type']; keys=np.array(p[f'tracks/{k}/keys'])
            w=6 if ty=='rotation_3d' else 5
            tr[(bone,ty)]=keys.reshape(-1,w); k+=1
        return L,tr
    def sample(s, name, fps=60):
        L,tr=s.clip(name); n=int(round(L*fps))+1; out=[]
        def at(arr,t,rot):
            ts=arr[:,0]; i=np.searchsorted(ts,t)
            if i<=0: v=arr[0,2:]
            elif i>=len(ts): v=arr[-1,2:]
            else:
                a=(t-ts[i-1])/max(ts[i]-ts[i-1],1e-9)
                v=slerp(qnorm(arr[i-1,2:]),qnorm(arr[i,2:]),a) if rot else arr[i-1,2:]+(arr[i,2:]-arr[i-1,2:])*a
            return qnorm(np.array(v)) if rot else np.array(v)
        order=[]
        seen=set()
        def add(b):
            if b in seen: return
            pb=s.parent.get(b)
            if pb: add(pb)
            seen.add(b); order.append(b)
        for b in s.parent: add(b)
        for f in range(n):
            t=min(f/fps,L); G={}; P={}; Lr={}
            for b in order:
                key=(b,'rotation_3d')
                q=at(tr[key],t,True) if key in tr else s.restrot.get(b,np.array([0,0,0,1.]))
                Lr[b]=q
                pb=s.parent.get(b)
                if pb is None:
                    pos=at(tr[(b,'position_3d')],t,False) if (b,'position_3d') in tr else s.restloc.get(b,s.restpos[b])
                    G[b]=q; P[b]=np.array(pos)
                else:
                    if (b,'position_3d') in tr and b=='Hips':
                        off=at(tr[(b,'position_3d')],t,False); P[b]=P[pb]+qrot(G[pb],off)
                    else:
                        P[b]=P[pb]+qrot(G[pb],s.off[b])
                    G[b]=qmul(G[pb],q)
            out.append((P,G,Lr))
        return out
if __name__=='__main__':
    c=Char(sys.argv[1]); fr=c.sample(sys.argv[2])
    P,G,_=fr[0]
    for b in ['Hips','Head','LeftHand','RightHand','LeftFoot','RightFoot']:
        print(b, np.round(P[b],3))
    print('roots',[b for b,p in c.parent.items() if p is None])
