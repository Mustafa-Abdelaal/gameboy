"""Copy mouth shapes from one model's face to another model's face with a DIFFERENT mesh.
python3 transfer_shapes.py from.glb to.glb out.glb [--mesh Face] [--to-mesh Face] [--open Mouth_A01] [--only a,b] [--prefix X_]
needs: numpy, scipy. How: line up the lips, then for every vertex of the new face find the nearest spot on the old face WHILE BOTH
MOUTHS ARE OPEN, teeth only against teeth, and copy the move. With mouths closed the lips touch, the search jumps from lip to lip and
the mouth stays shut. If the new face has no open shape, a rough one is made first (upper and lower lip kept apart by height)."""
import sys,os,argparse,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np; from scipy.spatial import cKDTree
from facecheck import Face; from shapes_core import normals,smooth
import patch_glb
def closest(Y,X,F,fl,yl):
    """for every point of Y: triangle of F (corners X) nearest to it, among triangles with the same label"""
    idx=np.empty((len(Y),3),int); W=np.empty((len(Y),3)); D=np.empty(len(Y))
    for q in np.unique(yl):
        T=F[(fl[F]==q).sum(1)>=2]; T=T if len(T) else F; A,B,C=X[T[:,0]],X[T[:,1]],X[T[:,2]]; ab,ac=B-A,C-A; a=(ab*ab).sum(1); b=(ab*ac).sum(1); c=(ac*ac).sum(1); den=np.maximum(a*c-b*b,1e-20)
        for v in np.flatnonzero(yl==q):
            p=Y[v]; ap=p-A; d1=(ab*ap).sum(1); d2=(ac*ap).sum(1); s=(c*d1-b*d2)/den; t=(a*d2-b*d1)/den; w=np.stack([1-s-t,s,t],1); e=np.where((w<0).any(1),np.inf,np.linalg.norm(p-(A*w[:,:1]+B*w[:,1:2]+C*w[:,2:]),axis=1))
            for i,j,P,Q in((0,1,A,B),(1,2,B,C),(0,2,A,C)):
                r=np.clip(((p-P)*(Q-P)).sum(1)/np.maximum(((Q-P)**2).sum(1),1e-20),0,1); d=np.linalg.norm(p-(P+(Q-P)*r[:,None]),axis=1); k=np.flatnonzero(d<e); e[k]=d[k]; w[k]=0; w[k,i]=1-r[k]; w[k,j]=r[k]
            i=e.argmin(); idx[v]=T[i]; W[v]=w[i]; D[v]=e[i]
    return idx,W,D
def labels(f,lips):
    """0 skin (or 0 above / 1 below the lip line when lips=True), then the loose parts inside the mouth from top to bottom"""
    y=f.P[f.lipv][:,1].mean(); N=f.m['NORMAL']; near=(abs(f.P[:,1]-y)<.0015)&(abs(f.P[:,0])<.02); o=np.zeros(len(f.P),int)
    if lips: o[np.where(near,N[:,1]>0,f.P[:,1]<y)]=1
    r=list(np.unique(f.part[f.teeth])); r.sort(key=lambda k:-f.P[f.part==k][:,1].mean())
    for q,k in enumerate(r): o[f.part==k]=2+q
    return o,{k for k in r}|{f.skin}
def transfer(a,b,open_shape='Mouth_A01',use_dst_open=True,only=None):
    la,lb=a.P[a.lipv],b.P[b.lipv]; s=np.ptp(lb[:,0])/np.ptp(la[:,0]); f=lambda l:np.array([0,l[:,1].mean(),l[:,2].max()])
    put=lambda P:(P-f(la))*s+f(lb); info={'scale':s}
    La,_=labels(a,True); Lb,use=labels(b,True); ok=np.isin(b.part,list(use))
    rim=cKDTree(b.P[b.border]).query(b.P)[0] if b.border.any() else np.ones(len(b.P)); fade=np.where(b.part==b.skin,smooth(rim/.008),1.)*ok
    n=np.bincount(b.w).astype(float)
    kinds=sorted(set(Lb[ok&(Lb>=2)])); hard=kinds[:2] if len(kinds)>=3 else []          # upper teeth, lower teeth; the third is the tongue
    def carry(M,T):
        d=(T[M[0]]*M[1][:,:,None]).sum(1)*s*fade[:,None]; c=np.zeros((len(n),3)); np.add.at(c,b.w,d); d=(c/n[:,None])[b.w]     # same place, same move: no cracks
        for q in hard: v=Lb==q; d[v]=d[v].mean(0)                            # teeth are hard: each row slides as one piece
        return d
    To=a.T[open_shape]
    if use_dst_open and open_shape in b.T: Do=b.T[open_shape]; info['way']='both open'
    else: Do=carry(closest(b.P,put(a.P),a.F,La,Lb),To); info['way']='rough open first'
    S=lambda L:np.where(L<2,0,L); M=closest(b.P+Do,put(a.P+To),a.F,S(La),S(Lb)); info['gap_mm']=(M[2][ok].mean()*1e3,M[2][ok].max()*1e3)
    al=a.m.get('COLOR_1', a.m.get('COLOR_0'));  # Blender writes the only colour layer of the small source file as COLOR_0

    if al is not None:                                                       # ink width (0 none, 0.5 full) rides along the same matches; eyes and other loose parts get none
        al=al[:,3]/(np.iinfo(al.dtype).max if al.dtype.kind=='u' else 1.); w=np.where(ok,(al[M[0]]*M[1]).sum(1),0.); w[Lb>=2]=0; info['ink']=(np.bincount(b.w,w)/n)[b.w]
    teeth=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../pipeline/mouth_source/teeth.json')))
    def tuck(d):                                                             # teeth only: a narrow upper row, the lower one out of sight
        for q,name in zip(hard,('upper','lower')):
            v=Lb==q; t=teeth[name]; x=b.P[v,0]+d[v,0]; d[v,0]+=(t['width']-1)*(x-x.mean()); d[v,1]-=t['down']; d[v,2]-=t['back']
        return d
    return {k:tuck(carry(M,a.T[k])) for k in (only or a.T)},info
if __name__=='__main__':
    p=argparse.ArgumentParser(); [p.add_argument(x) for x in('src','dst','out')]; p.add_argument('--mesh',default='Face'); p.add_argument('--to-mesh',default='Face'); p.add_argument('--open',default='Mouth_A01'); p.add_argument('--only'); p.add_argument('--prefix',default=''); p.add_argument('--ignore-dst-shapes',action='store_true'); p.add_argument('--ink',action='store_true'); o=p.parse_args()
    a,b=Face(o.src,o.mesh),Face(o.dst,o.to_mesh); R,i=transfer(a,b,o.open,not o.ignore_dst_shapes,o.only.split(',') if o.only else None); ink=i.pop('ink',None); print(i)
    patch_glb.patch(o.dst,[{'name':o.prefix+k,'mesh':o.to_mesh,'method':'given','move':d} for k,d in R.items()],o.out,ink=(o.to_mesh,ink) if o.ink and ink is not None else None)
