"""X1b: trade-off between catching planted mistakes and false alarms from small noise.
Only 'confident' words are checked: words whose clean value sits at least one margin away from both edges."""
import json, numpy as np, recipe, posewords as pw, x1_plants as X
BASE={'hand_height':0.05,'hand_forward':0.05,'hand_side':0.05,'elbow':10,'hands_apart':0.05,'chest_turn':5,'lean':3}
def changed(cv,nv,k):
    out=[]
    for name,v in nv.items():
        lo,hi,w,_=pw.spec(name); m=k*BASE[[b for b in BASE if name.endswith(b)][0]]; c=cv[name]
        if min(abs(c-lo),abs(c-hi))<m: continue          # not confident: too close to an edge
        if c<lo: bad=v>lo+m
        elif c>hi: bad=v<hi-m
        else: bad=v<lo-m or v>hi+m
        if bad: out.append(name)
    return out
import os
T=X.T; cache={}
res=[]
for f in sorted(os.listdir(T)):
    if not f.endswith('.json'): continue
    r=json.load(open(T+f)); cv=X.vals(r)
    pl={l:X.vals(a) for l,a in X.plants(r).items()}
    nz={(amp,s):X.vals(X.noisy(r,amp,s)) for amp in (5,10) for s in range(20)}
    cache[f]=(cv,pl,nz)
print('margin x | plants caught (of N) | noise ±5° flagged | noise ±10° flagged')
for k in (1,1.5,2,3,4):
    caught=n=f5=f10=0; byp={}
    for f,(cv,pl,nz) in cache.items():
        for l,v in pl.items():
            hit=any(changed(a,b,k) for a,b in zip(cv,v)); n+=1; caught+=hit
            byp.setdefault(l[:3],[0,0]); byp[l[:3]][0]+=hit; byp[l[:3]][1]+=1
        for (amp,s),v in nz.items():
            hit=any(changed(a,b,k) for a,b in zip(cv,v))
            if amp==5: f5+=hit
            else: f10+=hit
    print(f'{k} | {caught} of {n} | {f5} of 160 | {f10} of 160 |', ' '.join(f'{p}:{a}/{b}' for p,(a,b) in sorted(byp.items())))
