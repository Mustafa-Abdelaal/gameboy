"""D03 helper: lists the helper bones (ElbowPart1, WristAss, ShoulderPart1) and how far clips turn them. Usage: REPO=<repo> python3 -I helpers.py <char> <clip> ..."""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fk import Char, qmul, qinv
cid=sys.argv[1]; c=Char(cid)
hel=[n for n in c.parent if any(k in n for k in ('Part1','WristAss','Twist'))]
for h in hel: print(h,'<-',c.parent[h], np.round(c.restpos[h],3))
for clip in sys.argv[2:]:
    L,tr=c.clip(clip)
    for h in hel:
        k=(h,'rotation_3d')
        if k in tr:
            a=tr[k][:,2:]; q0=a[0]
            ang=[np.degrees(2*np.arccos(min(1,abs(np.dot(q0,q)/np.linalg.norm(q))))) for q in a]
            print(clip,h,'keys',len(a),'max change from first key %.1f deg'%max(ang))
        else: print(clip,h,'no track')
