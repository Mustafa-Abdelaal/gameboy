import sys; from glb import *
g=Glb('/root/w/repo/assets/characters/alice/alice.glb')
for n in ('Face','Face_Eye','Brow'):
    for r in g.mesh(g.name.index(n)):
        print(n,len(r['pos']),[ (k,round(1000*np.abs(v).max(),1)) for k,v in r['morph'].items() if np.abs(v).max()>1e-5])
r=g.mesh(g.name.index('Face_Eye'))[0]; P=g.skin(r)*1000; T=r['idx']
# upper-lid lower edge / lower-lid upper edge: rasterise dark lash texture alpha vs x columns
from PIL import Image
im=np.asarray(Image.open('/root/w/repo/assets/characters/alice/alice_eyes_Diffuse.png').convert('RGBA')); H,W=im.shape[:2]
def rast(P,x0=16,x1=62,y0=1575,y1=1620,s=.1):
    nx,ny=int((x1-x0)/s),int((y1-y0)/s); Z=np.full((ny,nx),-1e9); A=np.zeros((ny,nx,4),int)
    for t in T:
        a,b,c=P[t]
        if max(a[0],b[0],c[0])<x0 or min(a[0],b[0],c[0])>x1: continue
        i0,i1=[int(np.clip((v-x0)/s,0,nx)) for v in (min(a[0],b[0],c[0]),max(a[0],b[0],c[0])+s)]
        j0,j1=[int(np.clip((v-y0)/s,0,ny)) for v in (min(a[1],b[1],c[1]),max(a[1],b[1],c[1])+s)]
        if i1<=i0 or j1<=j0: continue
        X,Y=np.meshgrid(x0+(np.arange(i0,i1)+.5)*s,y0+(np.arange(j0,j1)+.5)*s)
        d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        u=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/d; v=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/d; w=1-u-v
        m=(u>=0)&(v>=0)&(w>=0); z=u*a[2]+v*b[2]+w*c[2]
        uv=u[...,None]*r['uv'][t[0]]+v[...,None]*r['uv'][t[1]]+w[...,None]*r['uv'][t[2]]
        px=im[(np.clip(uv[...,1]%1,0,.9999)*H).astype(int),(np.clip(uv[...,0]%1,0,.9999)*W).astype(int)]
        m&=(px[...,3]>127); s0=Z[j0:j1,i0:i1]; m&=z>s0; s0[m]=z[m]; A[j0:j1,i0:i1][m]=px[m]
    return Z,A
def lids(sh,x=(30,38,46)):
    """returns for columns x: (lower edge of upper lash band, top edge of the lower lash line); + how many mm open"""
    Q=r['pos'].copy()
    for k,v in sh.items(): Q=Q+v*r['morph'][k]
    Z,A=rast(g.skin(r,Q)*1000); o=[]
    for c in x:
        i=int((c-16)/.1); col=A[:,i]; cov=Z[:,i]>-1e8
        # opening = longest uncovered run between y 1575 and 1615 inside
        ys=np.where(~cov)[0]; best=(0,0,0); st=None
        for k in range(len(cov)+1):
            f=k<len(cov) and not cov[k]
            if f and st is None: st=k
            if not f and st is not None:
                if k-st>best[0]: best=(k-st,1575+st*.1,1575+k*.1)
                st=None
        o.append(tuple(round(b,1) for b in best[1:]))
    return o
if __name__=='__main__':
    print('cols 30,38,46: (lower edge, upper edge)')
    for sh in [{}]+[{k:1} for k in r['morph'] if k.startswith('Eye_') and not k.endswith('_R')]+[{'Eye_WinkB_L':w} for w in (.1,.2,.3,.4,.5,.75)]+[{'Eye_Tired':-w} for w in (.3,.6,1)]+[{'Eye_Ha':w} for w in (.5,1.5)]+[{'Eye_Tired':w} for w in (.25,.5,.75)]:
        print(sh,lids(sh))
