"""Which plants does the margin-1.5 check miss, and how far do their hands move?"""
import json, os, numpy as np, x1_plants as X
BASE={'hand_height':0.05,'hand_forward':0.05,'hand_side':0.05,'elbow':10,'hands_apart':0.05,'chest_turn':5,'lean':3}
import posewords as pw
def changed(cv,nv,k):
    out=[]
    for name,v in nv.items():
        lo,hi,w,_=pw.spec(name); m=k*BASE[[b for b in BASE if name.endswith(b)][0]]; c=cv[name]
        if min(abs(c-lo),abs(c-hi))<m: continue
        if c<lo: bad=v>lo+m
        elif c>hi: bad=v<hi-m
        else: bad=v<lo-m or v>hi+m
        if bad: out.append(name)
    return out
d=json.load(open('x1_results.json'))['rows']; cm={(x['template'],x['plant']):x['cm'] for x in d}
miss=[];hit=[]
for f in sorted(os.listdir(X.T)):
    if not f.endswith('.json'): continue
    r=json.load(open(X.T+f)); cv=X.vals(r)
    for l,a in X.plants(r).items():
        h=any(changed(p,q,1.5) for p,q in zip(cv,X.vals(a)))
        (hit if h else miss).append((f[:-5],l[:3],cm[(f[:-5],l)]))
print('caught',len(hit),'median cm',np.median([c for *_,c in hit]),'min',min(c for *_,c in hit))
print('missed',len(miss),'median cm',np.median([c for *_,c in miss]))
for m in miss: print(m)
print('caught with hand move >= 30 cm:',sum(c>=30 for *_,c in hit),'of',sum(c>=30 for *_,c in hit+miss))
