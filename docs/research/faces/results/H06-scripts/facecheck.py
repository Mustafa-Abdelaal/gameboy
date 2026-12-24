"""Measure face shapes in a .glb without opening Blender or Godot. python3 facecheck.py model.glb Face [recipes.json]
Reports per shape or mix: biggest move, cracks, flipped triangles, teeth poking through, lip opening, left/right balance."""
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np; from glb import G
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
def weld(P): return np.unique(np.round(P/1e-5).astype(np.int64),axis=0,return_inverse=True)[1].ravel()
def raster(P,F,res=2e-4,box=None):
    """front view depth map: nearest triangle (largest z) per cell"""
    lo,hi=box; W,H=np.ceil((hi-lo)/res).astype(int)+1; Z=np.full((H,W),-1e9); I=np.full((H,W),-1)
    q=(P[:,:2]-lo)/res
    for t,(a,b,c) in enumerate(F):
        A,B,C=q[a],q[b],q[c]; d=(B[0]-A[0])*(C[1]-A[1])-(B[1]-A[1])*(C[0]-A[0])
        if abs(d)<1e-9: continue
        x0,y0=np.maximum(np.floor(np.minimum(np.minimum(A,B),C)).astype(int),0); x1,y1=np.minimum(np.ceil(np.maximum(np.maximum(A,B),C)).astype(int),[W-1,H-1])
        if x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1))
        u=((B[0]-X)*(C[1]-Y)-(B[1]-Y)*(C[0]-X))/d; v=((C[0]-X)*(A[1]-Y)-(C[1]-Y)*(A[0]-X))/d; w=1-u-v
        k=(u>=-1e-6)&(v>=-1e-6)&(w>=-1e-6); z=u*P[a,2]+v*P[b,2]+w*P[c,2]; s=(slice(y0,y1+1),slice(x0,x1+1)); k&=z>Z[s]
        Z[s][k]=z[k]; I[s][k]=t
    return Z,I
class Face:
    def __init__(s,path,mesh='Face',surfaces=(0,)):
        s.m=G(path).mesh(mesh,surfaces); s.P=s.m['POSITION'].astype(float); s.F=s.m['F'].astype(int); s.T={k:v[0].astype(float) for k,v in s.m['T'].items()}
        s.w=weld(s.P); f=s.w[s.F]; n=s.w.max()+1
        _,l=connected_components(coo_matrix((np.ones(f.size),(f.ravel(),np.roll(f,1,1).ravel())),(n,n))); s.part=l[s.w]
        s.skin=np.bincount(s.part).argmax(); s.fskin=s.part[s.F[:,0]]==s.skin
        # outer skin = skin triangles seen from the front, or connected to them without crossing the lip line
        e=np.sort(np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),1); u,c=np.unique(e,axis=0,return_counts=True); s.border=np.isin(s.w,u[c==1])&(s.part==s.skin)  # open rim of the skin, where another mesh starts
        s.lip()
    def lip(s):
        """lip line: edges between skin seen from the front at rest and skin hidden in the mouth"""
        F=s.F[s.fskin]; N=np.cross(s.P[F[:,1]]-s.P[F[:,0]],s.P[F[:,2]]-s.P[F[:,0]]); s.Fs=F
        s.lipv=np.zeros(0,int); ok=[k for k in np.unique(s.part) if k!=s.skin and abs((s.P[s.part==k][:,0].max()+s.P[s.part==k][:,0].min())/2)<.003 and np.ptp(s.P[s.part==k][:,0])<.05 and s.P[s.part==k][:,2].max()<s.P[s.part==s.skin][:,2].max()-.005]; s.teeth=np.isin(s.part,ok); teeth=s.P[s.teeth]  # small loose parts on the centre line: teeth and tongue
        if not len(teeth): return
        lo=teeth.min(0)-[.004,.012,0]; hi=teeth.max(0)+[.004,.012,0]
        Z,I=raster(s.P,F,1e-4,(lo[:2],hi[:2])); c=s.P[F].mean(1)
        near=((c[:,:2]>lo[:2])&(c[:,:2]<hi[:2])).all(1); seen=np.zeros(len(F),bool); seen[np.unique(I[I>=0])]=True
        gx=((c[:,0]-lo[0])/1e-4).astype(int).clip(0,Z.shape[1]-1); gy=((c[:,1]-lo[1])/1e-4).astype(int).clip(0,Z.shape[0]-1)
        s.outer=~near|(Z[gy,gx]-c[:,2]<2e-4); 
        e={}
        for t,tri in enumerate(s.w[F]):
            for a,b in((0,1),(1,2),(2,0)): e.setdefault(tuple(sorted((tri[a],tri[b]))),[]).append(t)
        lw={v for k,t in e.items() if len(t)==2 and near[t].all() and s.outer[t[0]]!=s.outer[t[1]] for v in k}
        s.lipv=np.array([i for i in range(len(s.P)) if s.w[i] in lw and s.part[i]==s.skin])
    def mix(s,r): return sum((s.T[k]*v for k,v in r.items()),np.zeros_like(s.P))
    def measure(s,D):
        P=s.P+D; o={}; L=np.linalg.norm(D,axis=1); o['max_mm']=L.max()*1e3; o['moved']=int((L>5e-4).sum()); o['rim_mm']=L[s.border].max()*1e3 if s.border.any() else 0.
        c=np.zeros((s.w.max()+1,3)); k=np.bincount(s.w); np.add.at(c,s.w,D); o['crack_mm']=np.linalg.norm(D-(c/k[:,None])[s.w],axis=1).max()*2e3
        cr=lambda Q,F:np.cross(Q[F[:,1]]-Q[F[:,0]],Q[F[:,2]]-Q[F[:,0]])
        a,b=cr(s.P,s.F),cr(P,s.F); la,lb=np.linalg.norm(a,axis=1),np.linalg.norm(b,axis=1); big=(la>4e-7)&(lb>4e-7)  # ignore slivers under 0.2 mm2
        o['flips']=int(((a*b).sum(1)[big]<0).sum())
        if len(s.lipv):
            q=P[s.lipv]; o['wide_mm']=np.ptp(q[:,0])*1e3; mid=q[abs(q[:,0]-q[:,0].mean())<.2*np.ptp(q[:,0])]; o['open_mm']=np.ptp(mid[:,1])*1e3
            Fo=s.Fs[s.outer]; t=P[s.teeth]; lo=t.min(0)[:2]-.004; hi=t.max(0)[:2]+.004; Z,_=raster(P,Fo,2e-4,(lo,hi))
            g=((t[:,:2]-lo)/2e-4).round().astype(int); z=Z[g[:,1],g[:,0]]; d=np.where(z>-1e8,t[:,2]-z,-1); o['poke_mm']=max(0,d.max()*1e3)
        m=np.array([-1,1,1]); from scipy.spatial import cKDTree
        d,i=cKDTree(s.P).query(s.P*m); ok=d<5e-4; o['lr_diff_mm']=np.linalg.norm((D[i]*m-D)[ok],axis=1).max()*1e3 if ok.any() else np.nan; o['sym_base_mm']=d.max()*1e3
        return o
NEVER_WORSE=dict(crack_mm=.05,rim_mm=.05,flips=0,poke_mm=0.)       # allowed on a clean mesh; if the model's own shapes are already worse, their worst value is the limit
def verdict(o,own):
    bad=[f'{k} {o[k]:.4g} over {max(t,own.get(k,0)):.4g}' for k,t in NEVER_WORSE.items() if k in o and o[k]>max(t,own.get(k,0))+1e-6]
    if o['max_mm']<.5: bad.append('moves under 0.5 mm, nobody will see it')
    return 'FAIL: '+'; '.join(bad) if bad else 'ok'
if __name__=='__main__':
    f=Face(sys.argv[1],sys.argv[2]); R=json.load(open(sys.argv[3])) if len(sys.argv)>3 else {}; new=[]; loose=set()    # loose = eyeball surfaces, joined to nothing
    if 'new_shapes' in R: new=[r['name'] for r in R['new_shapes'] if r['mesh']==sys.argv[2]]; loose={r['name'] for r in R['new_shapes'] if r['method']=='scale_eyes'}; R={k:{k:1} for k in new}      # a recipe file: judge the new shapes against the model's own
    elif not R: R={k:{k:1} for k in f.T}                                                                                       # no list: just measure everything. Otherwise R is {"look": {"shape": amount}}
    own={}
    for k in f.T:
        if new and k not in new:
            for q,v in f.measure(f.T[k]).items(): own[q]=max(own.get(q,0),v)
    print('verts',len(f.P),'skin tris',f.fskin.sum(),'lip-line verts',len(f.lipv)); ks=None; fails=0
    for n,r in ([] if new else [('rest',{})])+list(R.items()):
        o=f.measure(f.mix(r)); v=verdict({**o,'rim_mm':0} if n in loose else o,own) if new else ''; fails+=v.startswith('FAIL')
        if ks is None: ks=list(o); print(f'{"":20}'+' '.join(f'{k:>11}' for k in ks)); own and print(f'{"worst of its own":20}'+' '.join(f'{own[k]:11.2f}' for k in ks))
        print(f'{n:20}'+' '.join(f'{o[k]:11.2f}' if isinstance(o[k],float) else f'{o[k]:11}' for k in ks),v)
    sys.exit(1 if fails else 0)
