"""Read the hand-made eye tracks in the Star Rail clips: gaze angles, jumps, holds, lids, head timing. gaze.py <char> [dump clip]"""
import sys,re,numpy as np; from srtracks import *; from glb import *
ch=sys.argv[1]; B='/root/w/repo/assets/characters/%s/'%ch
G=Glb(B+ch+'.glb'); idx={n:i for i,n in enumerate(G.name)}
def load():
    import pickle,os
    p=f'/tmp/{ch}.pk'
    if os.path.exists(p): return pickle.load(open(p,'rb'))
    a=g.animations(B+ch+'_imported.res'); out={}
    for n,c in a.items():
        d={}
        for typ,path,keys in g.tracks(c):
            b=path.split(':')[-1]
            if keys is None or typ not in('rotation_3d','position_3d','scale_3d'): continue
            if not re.search(r'(?i)eye|head|neck|spine|chest|hips|joint_face',b): continue
            d[(b,typ[:3])]=np.array(rows(keys,6 if typ=='rotation_3d' else 5),float)
        out[n]=(c.get('length',0),d)
    pickle.dump(out,open(p,'wb')); return out
def lerp(tr,t):
    T=tr[:,0]; V=tr[:,2:].copy()
    if V.shape[1]==4:
        for i in range(1,len(V)):
            if V[i]@V[i-1]<0: V[i]*=-1
    o=np.stack([np.interp(t,T,V[:,k]) for k in range(V.shape[1])],1)
    return o/np.linalg.norm(o,axis=1,keepdims=True) if V.shape[1]==4 else o
rest=lambda b:G.loc[idx[b]]
def locmats(d,b,t):
    L=rest(b); n=len(t); M=np.tile(np.eye(4),(n,1,1)); M[:]=L
    if (b,'rot') in d:
        q=lerp(d[(b,'rot')],t); s=np.linalg.norm(L[:3,:3],axis=0)
        for i in range(n): M[i,:3,:3]=qmat(q[i])*s
    if (b,'pos') in d: M[:,:3,3]=lerp(d[(b,'pos')],t)
    return M
def gaze(d,t,side):
    """yaw (+ own left), pitch (+ up) of the eye in face space, vs rest, degrees; uses eye_All, eye_, eyeEnd"""
    ch=['eye_All_','eye_','eyeEnd_']; M=np.tile(np.eye(4),(len(t),1,1)); R=np.eye(4)
    # face space = parent of eye_All; convert into model axes with rest globals
    P=G.g[G.parent[idx['eye_All_'+side]]][:3,:3]; P=P/np.linalg.norm(P,axis=0)
    for b in ch: M=M@locmats(d,b+side,t); R=R@rest(b+side)
    if side: pass
    D=np.einsum('nij,jk->nik',M[:,:3,:3],np.linalg.inv(R[:3,:3])); D=np.einsum('ij,njk,lk->nil',P,D,P)
    f=D@np.array([0,0,1.]); # displacement of iris too
    return np.degrees(np.arctan2(f[:,0],f[:,2])),np.degrees(np.arcsin(np.clip(f[:,1],-1,1))),M[:,:3,3]
if __name__=='__main__':
    A=load(); allj=[]
    for n,(ln,d) in A.items():
        if ('eye_L','rot') not in d: continue
        t=np.arange(0,ln+1e-6,1/60); y,p,_=gaze(d,t,'L'); yr,pr,_=gaze(d,t,'R')
        if max(np.ptp(y),np.ptp(p))<1: continue
        print(f"{n:28s} {ln:.2f}s L yaw {y.min():.0f}..{y.max():.0f} pitch {p.min():.0f}..{p.max():.0f} | R yaw {yr.min():.0f}..{yr.max():.0f} pitch {pr.min():.0f}..{pr.max():.0f}")
        if len(sys.argv)>2 and sys.argv[2]==n:
            for i in range(0,len(t)): print(i,round(y[i],1),round(p[i],1),round(yr[i],1),round(pr[i],1))
