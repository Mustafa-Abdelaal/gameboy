import sys, os, numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import fk
from bend import LIMBS, bend
cid,clip,limb=sys.argv[1:4]
ch=fk.Char(cid); rot,pos,n=ch.sample(clip)
G,P=ch.fk(rot,pos,n,bones=['LeftHand','RightHand','LeftFoot','RightFoot'])
a=bend(P,*LIMBS[limb])
print(cid,clip,limb,'frames',n,'peak %.0f at frame %d'%(a.max(),a.argmax()))
def runs(th):
    m=a>th; out=[]; i=0
    while i<n:
        if m[i]:
            j=i
            while j<n and m[j]: j+=1
            out.append((i,j-1)); i=j
        else: i+=1
    return out
for th in (90,120,140): print('  over %d: %s'%(th,runs(th)))
print('  every 6th frame:',' '.join('%d:%.0f'%(i,a[i]) for i in range(0,n,6)))
