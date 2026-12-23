"""D03 T1 library: k-means hand shapes over every frame (reads rows.json, which a_fingers.py writes in the current folder). Usage: python3 -I a_cluster.py 7"""
import json,sys,numpy as np
from collections import Counter
rows=json.load(open('rows.json'))
X=np.array([r[4]+[r[5]/60.0] for r in rows])
rng=np.random.default_rng(3)
def km(X,k,it=60):
    C=X[rng.choice(len(X),k,replace=False)]
    for _ in range(it):
        D=((X[:,None,:]-C[None])**2).sum(-1); a=D.argmin(1)
        C=np.array([X[a==j].mean(0) if (a==j).any() else C[j] for j in range(k)])
    return C,a,D.min(1).sum()
best=None
for k in range(4,11):
    res=[km(X,k) for _ in range(4)]; C,a,s=min(res,key=lambda r:r[2]); print('k',k,'sse',round(s,1))
    if k==int(sys.argv[1]): best=(C,a)
C,a=best
for j in np.argsort(C[:,:4].mean(1)):
    m=a==j; cs=Counter((rows[i][0]) for i in np.where(m)[0]); cl=Counter((rows[i][0]+':'+rows[i][1]) for i in np.where(m)[0])
    print(f"shape {j}: share {m.mean():.0%}  curl I M R L T {np.round(C[j,:5],2)} spread {C[j,5]*60:.0f}deg  heroes {dict(cs)}  top clips {cl.most_common(4)}")
