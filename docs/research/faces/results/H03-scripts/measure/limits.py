"""How far may Alice's iris turn or grow before it leaves the eye? numpy only. Left eye (+x). mm."""
from glb import *; from PIL import Image
import itertools
A='/root/w/repo/assets/characters/alice/'; X0,X1,Y0,Y1,S=12,66,1572,1622,.2
g=Glb(A+'alice.glb'); tex=lambda n:np.asarray(Image.open(A+n).convert('RGBA'))
NX,NY=int((X1-X0)/S),int((Y1-Y0)/S)
fe=g.mesh(g.name.index('Face_Eye'))[0]; pu=g.mesh(g.name.index('Pupil'))[0]; st=g.mesh(g.name.index('EyeStar'))[0]
imf=tex('alice_eyes_Diffuse.png'); H,W=imf.shape[:2]
def rast(P,r,im=None):
    Z=np.full((NY,NX),-1e9); C=np.zeros((NY,NX,3),int)
    T=r['idx']; Q=P[T]; ok=(Q[...,0].max(1)>X0)&(Q[...,0].min(1)<X1)&(Q[...,1].max(1)>Y0)&(Q[...,1].min(1)<Y1)
    for t in T[ok]:
        a,b,c=P[t]; lo=np.minimum(np.minimum(a,b),c); hi=np.maximum(np.maximum(a,b),c)
        i0,i1=np.clip([int((lo[0]-X0)/S),int((hi[0]-X0)/S)+1],0,NX); j0,j1=np.clip([int((lo[1]-Y0)/S),int((hi[1]-Y0)/S)+1],0,NY)
        if i1<=i0 or j1<=j0: continue
        X,Y=np.meshgrid(X0+(np.arange(i0,i1)+.5)*S,Y0+(np.arange(j0,j1)+.5)*S)
        d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        u=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/d; v=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/d; w=1-u-v
        m=(u>=0)&(v>=0)&(w>=0); z=u*a[2]+v*b[2]+w*c[2]
        if im is not None:
            uv=u[...,None]*r['uv'][t[0]]+v[...,None]*r['uv'][t[1]]+w[...,None]*r['uv'][t[2]]
            px=im[(np.clip(uv[...,1]%1,0,.9999)*H).astype(int),(np.clip(uv[...,0]%1,0,.9999)*W).astype(int)]; m&=px[...,3]>127
        s0=Z[j0:j1,i0:i1]; m&=z>s0; s0[m]=z[m]
        if im is not None: C[j0:j1,i0:i1][m]=px[m][:,:3]
    return Z,C
L1=g.name.index('+EyeBone L A01'); L2=g.name.index('+EyeBone L A02'); cache={}
def face(sh):
    k=tuple(sorted(sh.items()))
    if k not in cache:
        Q=fe['pos'].copy()
        for n,v in sh.items(): Q=Q+v*fe['morph'][n]
        Z,C=rast(g.skin(fe,Q)*1000,fe,imf); r_,g_,b_=C[...,0],C[...,1],C[...,2]
        ball=((r_>=249)&(g_>=242)&(b_>=238))|((abs(r_-198)<4)&(abs(g_-169)<4)&(abs(b_-161)<4))|((r_>198)&(r_<252)&(r_-g_<30)&(Z<108))
        cache[k]=(Z,ball&(Z<113))
    return cache[k]
def iris(yaw,pitch,sc=1):
    R=rot(yaw,pitch); g2=g.pose({L1:R}); 
    if sc!=1:
        o=g2[L2][:3,3].copy(); g2[L2]=g2[L2].copy(); g2[L2][:3,:3]*=sc
    P=g.skin(pu,g=g2)*1000; return rast(P,pu)[0],P
def measure(yaw,pitch,sc=1,sh={}):
    Zf,ball=face(sh); Zi,P=iris(yaw,pitch,sc); I=Zi>-1e8
    show=I&(Zi>Zf); inside=show&ball; poke=show&~ball
    xs=np.where(I.any(0))[0]; ys=np.where(I.any(1))[0]; cx=int((xs[0]+xs[-1])/2); area=I.sum()
    col=ball[:,cx]; cy=int((ys[0]+ys[-1])/2)
    yy=np.where(col)[0]
    top=bot=None
    if len(yy):
        # run containing (or nearest) iris centre
        runs=np.split(yy,np.where(np.diff(yy)>1)[0]+1); ru=max(runs,key=len); top=Y0+(ru[-1]+1)*S; bot=Y0+ru[0]*S
    it=Y0+(ys[-1]+1)*S; ib=Y0+ys[0]*S
    # white left on each side of the iris at the height of the opening middle
    row=ball[int(((top+bot)/2-Y0)/S)] if top else None; rx=np.where(row)[0]; ir=np.where(inside.any(0))[0]
    out=dict(vis=inside.sum()/area,poke=poke.sum()*S*S,irisTop=it,irisBot=ib,lidTop=top,lidBot=bot)
    if top and len(rx) and len(ir): out.update(whiteIn=(ir[0]-rx[0])*S,whiteOut=(rx[-1]-ir[-1])*S)
    return out
def f(m): return ' '.join(f"{k}={v:.2f}" if k=='vis' else f"{k}={v:.1f}" for k,v in m.items() if v is not None)
if __name__=='__main__':
    print('REST',f(measure(0,0)))
    for y in range(-24,25,3): print('yaw',y,f(measure(y,0)))
    for p in range(-15,16,3): print('pitch',p,f(measure(0,p)))
    for s in (.5,.6,.7,.8,.9,1.05,1.1,1.15,1.2,1.3): print('scale',s,f(measure(0,0,s)))
