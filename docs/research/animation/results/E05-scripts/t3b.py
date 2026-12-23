import sys; sys.path.insert(0,"/home/user/e05")
from common import *
import re
M=np.array([-1.0,1,1])
for c in HEROES:
    ch=char(c); rot,pos,n=ch.sample('Ani_Skill01')
    animated=[b for b in rot if b in ch.gpos]
    hum=set(ch.order) & set(['Hips','Spine','Chest','UpperChest','Neck','Head','Jaw']) | {b for b in ch.order if re.match(r'(Left|Right)',b)}
    extra=[b for b in animated if b not in hum]
    names=list(ch.gpos)
    P=np.array([ch.gpos[b] for b in names])
    center=paired=alone=0; alone_names=[]
    for b in extra:
        p=ch.gpos[b]
        if abs(p[0])<0.005: center+=1; continue
        d=np.linalg.norm(P-p*M,axis=1); j=np.argmin(d)
        if d[j]<0.01: paired+=1
        else: alone+=1; alone_names.append(b)
    side=sum(1 for b in extra if re.search(r'(_L_|_R_|_L$|_R$|L_|R_|Left|Right|_l_|_r_)',b))
    print(f"{c:10} animated extra bones {len(extra):3}: centre {center:3}, has a mirror twin {paired:3}, no twin {alone:3}; names with a side tag {side}; e.g. {alone_names[:6]}")
