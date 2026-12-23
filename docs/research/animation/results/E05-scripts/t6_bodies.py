import sys; sys.path.insert(0,"/home/user/e05")
from common import *
import os
R='/home/claude/gameboy/assets/characters'
def L(ch,a,b): return np.linalg.norm(ch.gpos[a]-ch.gpos[b])
print('char       hipsY  headY  arm/hipsY  leg/hipsY  shoulderW/hipsY  head-neck/hipsY')
for c in sorted(os.listdir(R)):
    if not os.path.exists(f'{R}/{c}/{c}.glb') or not os.path.exists(f'{R}/{c}/{c}_reset.res'): continue
    try:
        ch=char(c); g=ch.gpos; h=g['Hips'][1]
        arm=L(ch,'RightUpperArm','RightLowerArm')+L(ch,'RightLowerArm','RightHand')
        leg=L(ch,'RightUpperLeg','RightLowerLeg')+L(ch,'RightLowerLeg','RightFoot')
        sw=L(ch,'LeftUpperArm','RightUpperArm')
        print(f"{c:12} {h:5.2f} {g['Head'][1]:5.2f}  {arm/h:5.2f}  {leg/h:5.2f}  {sw/h:5.2f}  {(g['Head'][1]-g['Neck'][1])/h:5.2f}")
    except Exception as e: print(c,'skip',type(e).__name__,e)
