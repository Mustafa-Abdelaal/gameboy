import os as _os
_HERE=_os.path.dirname(_os.path.abspath(__file__))
_REPO=_os.environ.get('GAMEBOY_REPO', _os.path.abspath(_os.path.join(_HERE,'..','..','..','..','..')))

import sys, numpy as np; sys.path.insert(0,_HERE)
from fk import Char, qmul, qinv
def ang(q): return np.degrees(2*np.arccos(min(1.0,abs(q[3]))))
MAIN=['Hips','Spine','Chest','UpperChest','Neck','Head','LeftUpperArm','LeftLowerArm','RightUpperArm','RightLowerArm','LeftUpperLeg','LeftLowerLeg','RightUpperLeg','RightLowerLeg']
def kn(f,s):
    a=f[0][s+'UpperLeg']-f[0][s+'LowerLeg']; b=f[0][s+'Foot']-f[0][s+'LowerLeg']
    return 180-np.degrees(np.arccos(np.clip(np.dot(a,b)/np.linalg.norm(a)/np.linalg.norm(b),-1,1)))
cid=sys.argv[1]; step=int(sys.argv[2]); c=Char(cid)
for cl in sys.argv[3:]:
    fr=c.sample(cl); print('==',cid,cl,len(fr)-1,'frames')
    h0=fr[0][0]['Hips'][1]
    for i in range(0,len(fr),step):
        f=fr[i]; P=f[0]; v=P['Head']-P['Hips']; lean=np.degrees(np.arctan2(v[2],v[1]))
        sp=0 if i==0 else sum(ang(qmul(qinv(fr[i-1][2][b]),f[2][b])) for b in MAIN)
        print(f"{i:4d} hipsY {P['Hips'][1]:.2f} hipsZ {P['Hips'][2]-fr[0][0]['Hips'][2]:+.2f} hipsX {P['Hips'][0]-fr[0][0]['Hips'][0]:+.2f} headY {P['Head'][1]:.2f} lean {lean:+5.0f} kneeL {kn(f,'Left'):4.0f} kneeR {kn(f,'Right'):4.0f} handLY {P['LeftHand'][1]:.2f} handRY {P['RightHand'][1]:.2f} speed {sp:5.0f}")
