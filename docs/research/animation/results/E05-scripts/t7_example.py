import sys; sys.path.insert(0,"/home/user/e05")
from common import *
import anims
ch=char('welt')
MAIN=['Hips','Spine','Chest','UpperChest','Neck','Head','RightUpperArm','RightLowerArm','RightHand','LeftUpperArm','LeftLowerArm','LeftHand']
def run(name,clip,lib=None):
    if lib: ch.clips=anims.library(lib)
    rot,pos,n=ch.sample(clip)
    turn=np.zeros(n)
    for b in MAIN:
        if b in rot: turn=np.maximum(turn,[0]+[fk.qangle(rot[b][i],rot[b][i-1]) for i in range(1,n)])
    G,P=hands_rel(ch,rot,pos,n); sp=speed(P,'RightHand'); ph=phases(sp)
    frozen=[i for i in range(1,n-1) if turn[i]<0.05]
    print(name,'frames',n,'strike',ph['strike_start'],'-',ph['strike_end'],'(%d)'%ph['strike'],'peak hand %.2f m/frame'%ph['peak'],'still frames before strike',ph['wait'],'biggest turn %.0f'%turn.max(),'frozen frames',len(frozen), frozen[:20])
run('base','Ani_Skill01')
run('heavy','T','/home/user/gb_scratch/e05/heavy.res'); run('heavy2','T','/home/user/gb_scratch/e05/heavy2.res')
