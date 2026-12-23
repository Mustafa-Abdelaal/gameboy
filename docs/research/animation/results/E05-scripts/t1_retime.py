import sys; sys.path.insert(0,"/home/user/e05")
from common import *
import json
out=[]
for c in HEROES:
    ch=char(c)
    for clip in ['Ani_Skill01','Ani_Skill02']:
        if clip not in ch.clips: continue
        rot,pos,n=ch.sample(clip); G,P=hands_rel(ch,rot,pos,n)
        sl=speed(P,'LeftHand'); sr=speed(P,'RightHand')
        hand='RightHand' if sr.max()>=sl.max() else 'LeftHand'; sp=np.maximum(sl,sr)
        ph=phases(sp)
        # max per-frame turn of any main bone
        row=dict(char=c,clip=clip,frames=n,hand=hand,**{k:(round(float(v),3) if isinstance(v,float) else int(v)) for k,v in ph.items()})
        out.append(row)
        print(row)
json.dump(out,open('t1_phases.json','w'),indent=1)
