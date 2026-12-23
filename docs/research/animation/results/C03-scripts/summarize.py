import os as _os
_HERE=_os.path.dirname(_os.path.abspath(__file__))
_REPO=_os.environ.get('GAMEBOY_REPO', _os.path.abspath(_os.path.join(_HERE,'..','..','..','..','..')))

import sys,json,numpy as np; sys.path.insert(0,_HERE)
from fk import Char
d=json.load(open(_os.path.join(_HERE,'m1.json')))
def rng(cl,k,cids=None):
    v=[m[k] for m in d['clips'] if m['cl']==cl and (cids is None or m['cid'] in cids) and m[k] is not None]
    return f"{k}: median {np.median(v):.3g} range {min(v):.3g}-{max(v):.3g} (n={len(v)})" if v else k+': -'
HER=['welt','saber','archer','mydei','phainon','gilgamesh']
for cl in ['Ani_State_Stun','Ani_State_Stun_Loop','Ani_State_Stun_Recover','Ani_Hit_Stun','Ani_Die','Ani_Die_Loop','Ani_Revive','Ani_Break_Occur','Ani_Break_Loop','Ani_Break_Recover','Ani_Hit_Break','Ani_Die_Fly']:
    print('##',cl)
    for k in ['n','speed_f1','peak_speed_frame','last_moving','still_end','end_drop','lean_end','flat_max','dz_end']:
        print('  ',rng(cl,k))
# hero death beats
print('## hero death beats')
for cid in HER:
    c=Char(cid); fr=c.sample('Ani_Die'); y=np.array([f[0]['Hips'][1] for f in fr]); z=np.array([f[0]['Hips'][2] for f in fr]); 
    hd=np.array([f[0]['Head'] for f in fr]); hp=np.array([f[0]['Hips'] for f in fr]); v=hd-hp; lean=np.degrees(np.arctan2(v[:,2],v[:,1]))
    stand=y[0]; final=y[-1]
    back=int(np.argmin(z[:20])); backz=z[back]-z[0]; lean_back=lean[:25].min(); lb_f=int(lean[:25].argmin())
    vel=np.diff(y)
    cs=next(i for i in range(15,len(vel)) if vel[i]<-0.006)
    f90=next(i for i in range(len(y)) if y[i]<=final+0.1*(stand-final)) 
    fold=int(np.argmax(lean[f90-5:])+f90-5)
    hang_peak=int(np.argmax(y[5:cs+1])+5)
    print(f"{cid:10s} n {len(fr)-1} back {backz:+.2f}m@{back} lean_back {lean_back:+.0f}@{lb_f} hang_top {y[hang_peak]:.2f}@{hang_peak} collapse {cs}->{f90} ({f90-cs}f) fold max lean {lean[fold]:+.0f}@{fold} final hips {final:.2f} head {hd[-1,1]:.2f}")
