"""C03: measure Star Rail stagger, break, hit-while-down, death and revive clips (60 fps)."""
import os as _os
_HERE=_os.path.dirname(_os.path.abspath(__file__))
_REPO=_os.environ.get('GAMEBOY_REPO', _os.path.abspath(_os.path.join(_HERE,'..','..','..','..','..')))

import sys, json, numpy as np
sys.path.insert(0,_HERE)
from fk import Char, qmul, qinv
MAIN=['Hips','Spine','Chest','UpperChest','Neck','Head','LeftShoulder','LeftUpperArm','LeftLowerArm','LeftHand',
      'RightShoulder','RightUpperArm','RightLowerArm','RightHand','LeftUpperLeg','LeftLowerLeg','LeftFoot','RightUpperLeg','RightLowerLeg','RightFoot']
def ang(q): return np.degrees(2*np.arccos(min(1.0,abs(q[3]))))
def qd(a,b): return ang(qmul(qinv(a),b))
def posediff(fa,fb,c):
    return max(qd(fa[2][b],fb[2][b]) for b in MAIN if b in c.parent)
def meas(c,cl):
    fr=c.sample(cl); n=len(fr)-1
    bones=[b for b in MAIN if b in c.parent]
    hip=np.array([f[0]['Hips'] for f in fr]); head=np.array([f[0]['Head'] for f in fr])
    feet=np.array([(f[0]['LeftFoot']+f[0]['RightFoot'])/2 for f in fr])
    h0=hip[0,1]; dy=hip[:,1]-h0
    drop=-dy.min(); low=int(dy.argmin()); end_drop=-dy[-1]
    f50=int(np.argmax(-dy>=0.5*drop)) if drop>0.02 else None
    f90=int(np.argmax(-dy>=0.9*drop)) if drop>0.02 else None
    d=hip-hip[0]; dz_end=d[-1,2]; dx_end=d[-1,0]; flat=np.linalg.norm(d[:,[0,2]],axis=1)
    # lean: hips->head vector angle from vertical, signed by z (forward +)
    v=head-hip; lean=np.degrees(np.arctan2(v[:,2],v[:,1]))
    spd=np.array([0]+[sum(qd(fr[i-1][2][b],fr[i][2][b]) for b in bones) for i in range(1,len(fr))])
    pk=int(spd[1:].argmax())+1
    mv=np.where(spd>3.0)[0]; last=int(mv.max()) if len(mv) else 0
    # bounces: local minima of hips height after first reaching 90% drop, rise >2cm between
    b=0
    if f90 is not None:
        y=dy[f90:]; lo=y[0]; rising=False
        for v_ in y[1:]:
            if not rising and v_>lo+0.02: rising=True; hi=v_
            elif rising:
                hi=max(hi,v_)
                if v_<hi-0.02: b+=1; rising=False; lo=v_
            if not rising: lo=min(lo,v_)
    knee=max(max(qd(np.array([0,0,0,1.]),f[2][k]) for k in ('LeftLowerLeg','RightLowerLeg')) for f in fr)
    return dict(cid=c.cid,cl=cl,n=n,h0=round(h0,3),drop=round(drop,3),low=low,end_drop=round(end_drop,3),f50=f50,f90=f90,
        dz_end=round(dz_end,3),dx_end=round(dx_end,3),flat_max=round(flat.max(),3),
        lean0=round(lean[0],1),lean_min=round(lean.min(),1),lean_max=round(lean.max(),1),lean_end=round(lean[-1],1),
        head_end=round(head[-1,1],3),head_min=round(head[:,1].min(),3),
        peak_speed_frame=pk,peak_speed=round(spd[pk],0),speed_f1=round(spd[1],0) if n>0 else 0,last_moving=last,still_end=n-last,bounces=b,knee_max=round(knee,0))
HER=['welt','saber','archer','mydei','phainon','gilgamesh']; EN=['flame_reaver','aml_minion02','aml_minion03']
out=[]; joins=[]
for cid in HER+EN:
    c=Char(cid); c.cid=cid; names=list(c.lib[2][-1][2]['_data'].keys())
    want=[x for x in names if any(k in x for k in ('Stun','Break','Die','Revive'))]
    S={}
    for cl in want+['Ani_StandBy']:
        if cl not in names: continue
        S[cl]=c.sample(cl)
        if cl!='Ani_StandBy':
            m=meas(c,cl); out.append(m)
            print(json.dumps(m))
    def J(a,ai,b,bi,label):
        if a in S and b in S:
            v=posediff(S[a][ai],S[b][bi],c); joins.append(dict(cid=cid,join=label,deg=round(v,1))); print('JOIN',cid,label,round(v,1))
    for p in [('Ani_State_Stun','Ani_State_Stun_Loop','Ani_State_Stun_Recover','Ani_Hit_Stun'),('Ani_Break_Occur','Ani_Break_Loop','Ani_Break_Recover','Ani_Hit_Break')]:
        st,lp,rc,hs=p
        J('Ani_StandBy',0,st,0,'idle->start(first frame)')
        J(st,-1,lp,0,'start end->loop start'); J(lp,-1,lp,0,'loop seam'); J(lp,0,rc,0,'loop->recover start')
        J(rc,-1,'Ani_StandBy',0,'recover end->idle'); J(lp,0,hs,0,'loop->hit-while-down start'); J(hs,-1,lp,0,'hit-while-down end->loop')
    J('Ani_Die',-1,'Ani_Die_Loop',0,'die end->die loop'); J('Ani_Die_Loop',-1,'Ani_Die_Loop',0,'die loop seam')
    J('Ani_Die',-1,'Ani_Revive',0,'die end->revive start'); J('Ani_Revive',-1,'Ani_StandBy',0,'revive end->idle')
json.dump(dict(clips=out,joins=joins),open(_os.path.join(_HERE,'m1.json'),'w'),indent=1)
