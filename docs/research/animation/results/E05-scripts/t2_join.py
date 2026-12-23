import sys; sys.path.insert(0,"/home/user/e05")
from common import *
import anims
ch=char('welt')
MAIN=['Hips','Spine','Chest','UpperChest','Neck','Head','RightUpperArm','RightLowerArm','RightHand','LeftUpperArm','LeftLowerArm','LeftHand','RightUpperLeg','LeftUpperLeg']
for name in sys.argv[1:]:
    ch.clips=anims.library(f'/home/user/gb_scratch/e05/{name}.res')
    rot,pos,n=ch.sample('T')
    turn=np.zeros(n)
    for b in MAIN:
        if b in rot:
            q=rot[b]; d=[0]+[fk.qangle(q[i],q[i-1]) for i in range(1,n)]
            turn=np.maximum(turn,d)
    G,P=hands_rel(ch,rot,pos,n); sp=speed(P,'RightHand')
    lo,hi=30,52
    print(name, 'frames 30-51 biggest turn/frame:', ' '.join(f'{x:.1f}' for x in turn[lo:hi]))
    print(' '*len(name), 'hand cm/frame          :', ' '.join(f'{100*x:.1f}' for x in sp[lo:hi]))
