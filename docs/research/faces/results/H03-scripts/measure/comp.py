from shapes import *
# weld by position, components
key={};w=np.array([key.setdefault(tuple(np.round(p,2)),len(key)) for p in P]); par=list(range(len(key)))
def f(a):
    while par[a]!=a: par[a]=par[par[a]]; a=par[a]
    return a
for t in T:
    a,b,c=(f(w[i]) for i in t); par[b]=a; par[f(c)]=a
C=np.array([f(x) for x in w]); T1=C[T[:,0]]
for c in np.unique(T1):
    v=np.where(C==c)[0]; q=P[v]
    mv={k:round(1000*np.abs(r['morph'][k][v]).max(),1) for k in ('Eye_WinkB_L','Eye_Ha','Eye_WDown','Eye_Tired','Eye_Lowereyelid')}
    uv=r['uv'][v].mean(0); px=im[(np.clip(r['uv'][v][:,1]%1,0,.999)*H).astype(int),(np.clip(r['uv'][v][:,0]%1,0,.999)*W).astype(int)].mean(0).round()
    if q[:,0].max()>0: print(c,len(v),(T1==c).sum(),'x',q[:,0].min().round(1),q[:,0].max().round(1),'y',q[:,1].min().round(1),q[:,1].max().round(1),'z',q[:,2].min().round(1),q[:,2].max().round(1),px,mv)
